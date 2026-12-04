#
# Copyright (C) 2026 Dan Brown
# SPDX-License-Identifier: GPL-3.0-or-later
#
"""Who may ask for keys (DESIGN 9.2), and when reconcile slows down (6.2), with the NS8 agent stubbed out."""
import os
import sys
import types
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', 'imageroot', 'pypkg'))

# The NS8 agent exists only on a node.
_agent = sys.modules.get('agent') or types.ModuleType('agent')
_agent.SD_INFO, _agent.SD_WARNING = '<6>', '<4>'
_agent.tasks = getattr(_agent, 'tasks', None) or types.ModuleType('agent.tasks')
sys.modules.setdefault('agent', _agent)
sys.modules.setdefault('agent.tasks', _agent.tasks)

from pdnsmodule import actions, core, nsplatform as ns  # noqa: E402


class Callers(unittest.TestCase):
    def reaches_the_action(self, action, caller, request):
        """True when the caller check passes, False when it refuses."""
        class Reached(Exception):
            pass

        with mock.patch.dict(os.environ, {'AGENT_TASK_USER': caller}), \
                mock.patch.object(ns, 'log'), \
                mock.patch.object(actions.config, 'env', side_effect=Reached):
            try:
                actions.ACTIONS[action](request)
            except Reached:
                return True
            except core.ActionError as e:
                self.assertEqual(e.code, 'caller_not_allowed')
                return False
        self.fail('the action did not read its settings')

    def test_only_dnshelper_gets_the_api_key(self):
        for caller, allowed in (('module/dnshelper1', True), ('module/dnshelper12', True),
                                ('admin', True), ('cluster', True), ('', False),
                                ('module/mail1', False), ('module/powerdns1', False), ('module/dnshelper', False),
                                ('module/dnshelperx1', False), ('module/xdnshelper1', False),
                                ('module/dnshelper1\n', False), ('module/', False)):
            with self.subTest(caller=caller):
                self.assertEqual(self.reaches_the_action('get-provider-config', caller, {}), allowed)

    def test_a_secondary_registers_only_itself(self):
        for action in ('register-secondary', 'unregister-secondary'):
            for caller, allowed in (('module/powerdns2', True), ('admin', True), ('', False),
                                    ('module/powerdns3', False), ('module/powerdns22', False),
                                    ('module/mail1', False), ('module/dnshelper1', False)):
                with self.subTest(action=action, caller=caller):
                    request = {'module_id': 'powerdns2', 'address': '10.5.4.2'}
                    self.assertEqual(self.reaches_the_action(action, caller, request), allowed)

    def test_a_task_without_a_user_is_refused(self):
        with mock.patch.dict(os.environ), mock.patch.object(ns, 'log'):
            os.environ.pop('AGENT_TASK_USER', None)
            for action in ('get-provider-config', 'register-secondary', 'unregister-secondary'):
                with self.subTest(action=action), self.assertRaises(core.ActionError) as refused:
                    actions.ACTIONS[action]({'module_id': 'powerdns2', 'address': '10.5.4.2'})
                self.assertEqual(refused.exception.code, 'caller_not_allowed')

    def test_another_module_cannot_register_under_its_own_name(self):
        self.assertFalse(self.reaches_the_action('register-secondary', 'module/mail1',
                                                 {'module_id': 'mail1', 'address': '10.5.4.2'}))


class Timer(unittest.TestCase):
    def commands(self, role, standby=False, pending=False, siblings=(), start_result=0):
        with mock.patch.dict(os.environ, {'MODULE_ID': 'powerdns1'}), \
                mock.patch.multiple(ns, redis=mock.DEFAULT, leave_standby_if_possible=mock.DEFAULT,
                                    ensure_soa_edit=mock.DEFAULT, register_service=mock.DEFAULT, log=mock.DEFAULT,
                                    other_primaries=mock.Mock(return_value=[]), primaries=mock.Mock(return_value=[]),
                                    service_active=mock.Mock(return_value=True),
                                    sibling_instances=mock.Mock(return_value=list(siblings))), \
                mock.patch.multiple(ns.config, is_standby=mock.Mock(return_value=standby),
                                    is_copy_pending=mock.Mock(return_value=pending), set_copy_pending=mock.DEFAULT), \
                mock.patch.object(ns.subprocess, 'run') as run:
            run.return_value.returncode = start_result
            ns.reconcile({'POWERDNS_ROLE': role} if role else {})
            return [c.args[0][2:] for c in run.call_args_list]

    def test_a_settled_primary_slows_down(self):
        self.assertEqual(self.commands('primary'), [['start', ns.HOURLY_TIMER], ['stop', ns.MINUTE_TIMER]])

    def test_the_minute_timer_stays_when_the_hourly_one_fails(self):
        self.assertEqual(self.commands('primary', start_result=1), [['start', ns.HOURLY_TIMER]])

    def test_everything_that_waits_keeps_the_minute_timer(self):
        self.assertEqual(self.commands('secondary'), [])
        self.assertEqual(self.commands('primary', standby=True), [])
        self.assertEqual(self.commands('primary', pending=True, siblings=['powerdns2']), [])
        self.assertEqual(self.commands(''), [])


if __name__ == '__main__':
    unittest.main()
