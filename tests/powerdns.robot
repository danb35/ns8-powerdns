*** Settings ***
Library    SSHLibrary

*** Variables ***
${ADMIN_USER}    admin
${ADMIN_PASSWORD}    Nethesis,1234
${module_id}    ${EMPTY}
${ZONE}    robot.example
${EXTERNAL_SECRET}    ${EMPTY}
${dnshelper_id}    ${EMPTY}
${ZONE2}    second.robot.example
# install: the image under test on a clean node. update: the stable release from
# ns8-repomd, upgraded to the image under test once it is configured. Set by the CI.
${SCENARIO}    install
${REPOMD_URL}    https://danb35.github.io/ns8-repomd/

*** Keywords ***
Login to cluster-admin
    New Page    https://${NODE_ADDR}/cluster-admin/
    Fill Text    text="Username"    ${ADMIN_USER}
    Click    button >> text="Continue"
    Fill Text    text="Password"    ${ADMIN_PASSWORD}
    Click    button >> text="Log in"
    Wait For Elements State    css=#main-content    visible    timeout=10s

Run action
    [Arguments]    ${action}    ${data}={}
    ${output}  ${rc} =    Execute Command    api-cli run module/${module_id}/${action} --data '${data}'
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    ${parsed} =    Evaluate    json.loads(r'''${output}''' or '{}')    modules=json
    RETURN    ${parsed}

Run dnshelper action
    [Arguments]    ${action}    ${data}={}
    ${output}  ${rc} =    Execute Command    api-cli run module/${dnshelper_id}/${action} --data '${data}'
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    ${parsed} =    Evaluate    json.loads(r'''${output}''' or '{}')    modules=json
    RETURN    ${parsed}

dnshelper adopts
    [Arguments]    ${zone}    ${credential}
    ${out} =    Run dnshelper action    list-zones
    # A comprehension cannot see Robot's $variables past its first iterable: pass the zone as text
    ${found} =    Evaluate    [z['credential'] for z in $out['zones'] if z['zone'] == '${zone}']
    Should Be Equal    ${found}    ${{ [$credential] }}

dnshelper does not have
    [Arguments]    ${zone}
    ${out} =    Run dnshelper action    list-zones
    ${names} =    Evaluate    [z['zone'] for z in $out['zones']]
    Should Not Contain    ${names}    ${zone}

Run cluster action
    [Arguments]    ${action}    ${data}={}
    ${output}  ${rc} =    Execute Command    api-cli run cluster/${action} --data '${data}'
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    ${parsed} =    Evaluate    json.loads(r'''${output}''' or '{}')    modules=json
    RETURN    ${parsed}

The zone serves the same DS record
    [Arguments]    ${expected}
    ${out} =    Run action    get-zone    {"zone":"${ZONE}"}
    Should Be Equal    ${out}[ds_records][0]    ${expected}
    ${status} =    Run action    get-dns-status
    Should Not Be True    ${status}[standby]

Refused action
    [Arguments]    ${action}    ${data}    ${code}
    ${output}  ${stderr}  ${rc} =    Execute Command    api-cli run module/${module_id}/${action} --data '${data}'
    ...    return_rc=True    return_stderr=True
    Should Not Be Equal As Integers    ${rc}  0
    Should Contain    ${output}${stderr}    ${code}

The timers have slowed down
    ${hourly} =    Execute Command    runagent -m ${module_id} systemctl --user is-active powerdns-reconcile-hourly.timer
    Should Be Equal    ${hourly}    active
    ${minute} =    Execute Command    runagent -m ${module_id} systemctl --user is-active powerdns-reconcile.timer
    Should Be Equal    ${minute}    inactive

Serial on the VPN address
    # Asks the running server over DNS, with the module's own stub resolver
    ${vpn} =    Execute Command    redis-cli hget node/1/vpn ip_address
    ${serial} =    Execute Command
    ...    runagent -m ${module_id} python3 -c "import os,sys; sys.path.insert(0, os.environ['AGENT_INSTALL_DIR'] + '/pypkg'); from pdnsmodule import dnsutil; print(dnsutil.soa_serial('${vpn}', '${ZONE}'))"
    RETURN    ${serial}

Open page
    [Arguments]    ${page}    ${heading}    ${shot}
    Go To    https://${NODE_ADDR}/cluster-admin/#/apps/${module_id}?page=${page}
    Wait For Elements State    iframe >>> h2 >> text="${heading}"    visible    timeout=30s
    Sleep    5s
    Take Screenshot    filename=${OUTPUT DIR}/browser/screenshot/${shot}.png

Open zone details
    # What the registrar needs, then the delegation check. The test zone is not delegated,
    # so the check shows the not-delegated and unknown lines.
    Click    iframe >>> button >> text="Details"
    Wait For Elements State    iframe >>> text="At the registrar"    visible    timeout=30s
    Sleep    2s
    Take Screenshot    filename=${OUTPUT DIR}/browser/screenshot/5._Zone_details.png
    Click    iframe >>> button >> text="Check the parent zone"
    Wait For Elements State    iframe >>> .check-delay    visible    timeout=60s
    Scroll To Element    iframe >>> .check-delay
    Sleep    2s
    Take Screenshot    filename=${OUTPUT DIR}/browser/screenshot/6._Delegation_check.png
    Keyboard Key    press    Escape

*** Test Cases ***
Check if powerdns is installed correctly
    IF    '${SCENARIO}' == 'update'
        # powerdns is not in the default repositories: by name, NS8 picks the stable release of ours
        Run cluster action    add-repository    {"name":"danb35","url":"${REPOMD_URL}","status":true}
        ${output}  ${rc} =    Execute Command    add-module powerdns 1
        ...    return_rc=True
    ELSE
        ${output}  ${rc} =    Execute Command    add-module ${IMAGE_URL} 1
        ...    return_rc=True
    END
    Should Be Equal As Integers    ${rc}  0
    &{output} =    Evaluate    ${output}
    Set Global Variable    ${module_id}    ${output.module_id}

Take screenshots of the first configuration
    [Tags]    ui
    # On the update leg this page would show the stable release, not the image under test
    Skip If    '${SCENARIO}' == 'update'    the update leg is still on the stable release here
    Import Library    Browser
    New Browser    chromium    headless=True
    New Context    ignoreHTTPSErrors=True
    Login to cluster-admin
    Open page    settings    Settings    1._First_configuration
    Close Browser

Check that an unconfigured instance has nothing to list
    ${config} =    Run action    get-configuration
    Should Not Be True    ${config}[configured]
    Refused action    list-zones    {}    not_configured

Check if powerdns can be configured as primary
    Run action    configure-module
    ...    {"role":"primary","ns_name":"ns1.robot.example","hostmaster":"hostmaster@robot.example","listen_addresses":[]}
    ${config} =    Run action    get-configuration
    Should Be Equal    ${config}[role]    primary
    Should Be True    ${config}[configured]

Check that the role cannot change
    Refused action    configure-module    {"role":"secondary","ns_name":"ns1.robot.example","primary":"x"}    role_change_not_supported

Check that the API key is not in the environment
    ${rc} =    Execute Command    runagent -m ${module_id} grep -qi api_key environment
    ...    return_rc=True  return_stdout=False
    Should Not Be Equal As Integers    ${rc}  0

Check that the service key is registered
    ${output} =    Execute Command    redis-cli hget module/${module_id}/srv/tcp/powerdns-api port
    Should Not Be Empty    ${output}

Check that a zone can be added and is served
    ${out} =    Run action    add-zone    {"zone":"${ZONE}"}
    Should Be Equal    ${out}[glue][0][ns_name]    ns1.robot.example
    ${serial} =    Serial on the VPN address
    Should Match Regexp    ${serial}    ^[0-9]+$

Check that records can be written
    Run action    set-records    {"zone":"${ZONE}","records":[{"name":"www","type":"A","ttl":300,"data":"192.0.2.1"},{"name":"@","type":"TXT","ttl":300,"data":"v=spf1 -all"}]}
    ${out} =    Run action    get-records    {"zone":"${ZONE}"}
    Should Be True    ${out}[editable]
    Refused action    set-records    {"zone":"${ZONE}","records":[{"name":"@","type":"NS","data":"x.example.org"}]}    apex_protected

Check that DNSSEC can be enabled and shows a DS record
    ${out} =    Run action    update-zone    {"zone":"${ZONE}","dnssec":true}
    Should Be True    ${out}[dnssec]
    Should Match Regexp    ${out}[ds_records][0]    ^[0-9]+ 13 2 [0-9a-f]{64}$$

Check that an external secondary can be added
    ${out} =    Run action    add-external-secondary
    ...    {"name":"Robot provider","notify":["192.0.2.53"],"ns_names":["ns1.provider.example"],"zones":["${ZONE}"]}
    Should Be Equal    ${out}[secondary][id]    ext1
    Should Be Equal    ${out}[key][key_name]    powerdns-ext1
    Set Global Variable    ${EXTERNAL_SECRET}    ${out}[key][secret]
    ${key} =    Run action    get-external-secondary-key    {"id":"ext1"}
    Should Be Equal    ${key}[secret]    ${EXTERNAL_SECRET}
    ${zone} =    Run action    get-zone    {"zone":"${ZONE}"}
    ${names} =    Evaluate    [n['ns_name'] for n in $zone['name_servers']]
    Should Contain    ${names}    ns1.provider.example
    ${list} =    Run action    list-secondaries
    Should Be Equal    ${list}[external][0][name]    Robot provider
    Refused action    add-external-secondary    {"name":"robot provider","notify":["192.0.2.54"]}    name_exists
    Refused action    add-external-secondary
    ...    {"name":"Wide","notify":["192.0.2.54"],"auth":"ip","transfer_from":["0.0.0.0/0"]}    network_too_wide

Check that dnshelper adopts the zones when it is installed
    # dnshelper is in NethForge, which every cluster has but disabled
    Run cluster action    alter-repository    {"name":"nethforge","status":true}
    ${output}  ${rc} =    Execute Command    add-module dnshelper 1
    ...    return_rc=True
    Should Be Equal As Integers    ${rc}  0
    &{output} =    Evaluate    ${output}
    Set Global Variable    ${dnshelper_id}    ${output.module_id}
    # its create-module runs sync-powerdns: a credential named after the primary, and its zones
    Wait Until Keyword Succeeds    2 min    10 sec    dnshelper adopts    ${ZONE}    ${module_id}

Check that powerdns hands the records over to dnshelper
    ${out} =    Run action    get-records    {"zone":"${ZONE}"}
    Should Be True    ${out}[managed_by_dnshelper]
    Should Be Equal    ${out}[dnshelper_module_id]    ${dnshelper_id}
    Should Not Be True    ${out}[editable]
    Refused action    set-records    {"zone":"${ZONE}","records":[{"name":"www","type":"A","ttl":300,"data":"192.0.2.9"}]}    managed_by_dnshelper

Check that a record written by dnshelper is served
    ${before} =    Serial on the VPN address
    Run dnshelper action    set-records    {"zone":"${ZONE}","records":[{"name":"api","type":"A","ttl":300,"data":"192.0.2.2"}]}
    ${out} =    Run action    get-records    {"zone":"${ZONE}"}
    ${found} =    Evaluate    [r['data'] for r in $out['records'] if r['type'] == 'A' and r['name'].split('.')[0] == 'api']
    Should Be Equal    ${found}    ${{ ['192.0.2.2'] }}
    # SOA-EDIT-API raises the serial on every change through the API
    ${after} =    Serial on the VPN address
    Should Be True    ${after} > ${before}

Check that dnshelper follows zones added and removed in powerdns
    # powerdns-zones-changed events, not a sync run by hand
    Run action    add-zone    {"zone":"${ZONE2}"}
    Wait Until Keyword Succeeds    2 min    5 sec    dnshelper adopts    ${ZONE2}    ${module_id}
    Run action    remove-zone    {"zone":"${ZONE2}"}
    Wait Until Keyword Succeeds    2 min    5 sec    dnshelper does not have    ${ZONE2}

Check that the configuration survives the update to the image under test
    Skip If    '${SCENARIO}' != 'update'    scenario is ${SCENARIO}, nothing to update
    ${config} =    Run action    get-configuration
    ${zones} =    Run action    list-zones
    ${records} =    Run action    get-records    {"zone":"${ZONE}"}
    # Not ${zone}: Robot variable names ignore case, so that would replace ${ZONE}
    ${zone_info} =    Run action    get-zone    {"zone":"${ZONE}"}
    ${rc} =    Execute Command
    ...    api-cli run update-module --data '{"force":true,"module_url":"${IMAGE_URL}","instances":["${module_id}"]}'
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0
    ${running} =    Execute Command    redis-cli hget module/${module_id}/environment IMAGE_URL
    Should Be Equal    ${running}    ${IMAGE_URL}
    Wait Until Keyword Succeeds    3 min    10 sec    The zone serves the same DS record    ${zone_info}[ds_records][0]
    ${after} =    Run action    get-configuration
    FOR    ${key}    IN    role    ns_name    hostmaster    listen_addresses    advertise
    ...    soa_refresh    soa_retry    soa_expire    soa_minimum    vpn_address    vpn_port
        Should Be Equal    ${after}[${key}]    ${config}[${key}]    ${key} changed in the update
    END
    ${after} =    Run action    list-zones
    Should Be Equal    ${after}    ${zones}
    ${after} =    Run action    get-records    {"zone":"${ZONE}"}
    Should Be Equal    ${after}[records]    ${records}[records]
    Should Be True    ${after}[managed_by_dnshelper]
    dnshelper adopts    ${ZONE}    ${module_id}
    ${key} =    Run action    get-external-secondary-key    {"id":"ext1"}
    Should Be Equal    ${key}[secret]    ${EXTERNAL_SECRET}
    ${output} =    Execute Command    redis-cli hget module/${module_id}/srv/tcp/powerdns-api port
    Should Not Be Empty    ${output}
    ${serial} =    Serial on the VPN address
    Should Match Regexp    ${serial}    ^[0-9]+$

Check that a caller without a name gets no keys
    # api-cli as root sends no user. dnshelper, which has a name, adopted the zones above.
    # After the update case: the stable release still answers.
    Refused action    get-provider-config    {}    caller_not_allowed
    Refused action    register-secondary    {"module_id":"powerdns99","address":"10.5.4.99"}    caller_not_allowed

Check that a settled primary reconciles every hour
    # After the update case: until then the update leg runs the stable release
    Wait Until Keyword Succeeds    2 min    5 sec    The timers have slowed down
    # A restart begins with the minute timer again, which hands over to the hourly one
    ${rc} =    Execute Command
    ...    runagent -m ${module_id} bash -c 'systemctl --user stop powerdns-reconcile-hourly.timer && systemctl --user restart powerdns.service'
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0
    Wait Until Keyword Succeeds    2 min    5 sec    The timers have slowed down

Take screenshots of the configured pages
    [Tags]    ui
    Import Library    Browser
    New Browser    chromium    headless=True
    New Context    ignoreHTTPSErrors=True
    Login to cluster-admin
    Open page    status    Status    2._Status
    Open page    settings    Settings    3._Settings
    Open page    zones    Zones    4._Zones
    Open zone details
    Open page    records&zone=${ZONE}    Records    7._Records
    Open page    replication    Replication    8._Replication
    Open page    about    About    9._About
    Close Browser

Check that the backup scripts make a usable copy
    ${rc} =    Execute Command    runagent -m ${module_id} bash -c 'module-dump-state && test -s pdns.sqlite3.backup && module-cleanup-state'
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

Check that a backup can be restored over the running instance
    # On one node the copy waits for the original, which the core removes when the restore succeeds.
    ${zone} =    Run action    get-zone    {"zone":"${ZONE}"}
    ${config} =    Run action    get-configuration
    ${repo} =    Run cluster action    add-backup-repository
    ...    {"name":"robot","provider":"cluster","password":"","parameters":{},"url":"webdav:http://${config}[vpn_address]:4694"}
    ${backup} =    Run cluster action    add-backup
    ...    {"name":"robot","instances":["${module_id}"],"repository":"${repo}[id]","schedule":"daily","schedule_hint":{},"retention":1,"enabled":true}
    Run cluster action    run-backup    {"id":${backup}}
    ${listing} =    Run cluster action    list-backups
    ${path} =    Evaluate    [i for b in $listing['backups'] if b['id'] == ${backup} for i in b['instances']][0]['repository_path']
    ${restored} =    Run cluster action    restore-module
    ...    {"repository":"${repo}[id]","path":"${path}","snapshot":"","node":1,"replace":true}
    Should Not Be Equal    ${restored}[module_id]    ${module_id}
    Set Global Variable    ${module_id}    ${restored}[module_id]
    Wait Until Keyword Succeeds    3 min    10 sec    The zone serves the same DS record    ${zone}[ds_records][0]
    Run cluster action    remove-backup    {"id":${backup}}
    Run cluster action    remove-backup-repository    {"id":"${repo}[id]"}

Check that dnshelper follows the restored instance
    # The restore replaces the module: the credential moves to the new id once the old one is gone.
    # Unstable until it has passed a few runs; it never ran outside the LAN cluster.
    [Tags]    unstable
    Wait Until Keyword Succeeds    3 min    10 sec    dnshelper adopts    ${ZONE}    ${module_id}

Check that the external secondary survived the restore and can be removed
    ${key} =    Run action    get-external-secondary-key    {"id":"ext1"}
    Should Be Equal    ${key}[secret]    ${EXTERNAL_SECRET}
    Run action    remove-external-secondary    {"id":"ext1"}
    ${list} =    Run action    list-secondaries
    Should Be Empty    ${list}[external]
    ${zone} =    Run action    get-zone    {"zone":"${ZONE}"}
    ${names} =    Evaluate    [n['ns_name'] for n in $zone['name_servers']]
    Should Not Contain    ${names}    ns1.provider.example

Check that a zone can be removed
    Run action    remove-zone    {"zone":"${ZONE}"}
    ${serial} =    Serial on the VPN address
    Should Be Equal    ${serial}    None
    Wait Until Keyword Succeeds    2 min    5 sec    dnshelper does not have    ${ZONE}

Check if powerdns is removed correctly
    ${rc} =    Execute Command    remove-module --no-preserve ${module_id}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0

Check that dnshelper can be removed after powerdns
    Skip If    '${dnshelper_id}' == ''    dnshelper was not installed
    ${rc} =    Execute Command    remove-module --no-preserve ${dnshelper_id}
    ...    return_rc=True  return_stdout=False
    Should Be Equal As Integers    ${rc}  0
