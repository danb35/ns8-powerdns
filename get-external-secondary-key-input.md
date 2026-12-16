# get-external-secondary-key input Schema

```txt
http://schema.nethserver.org/powerdns/get-external-secondary-key-input.json
```

The TSIG key of a secondary outside the cluster

| Abstract            | Extensible | Status         | Identifiable | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                                     |
| :------------------ | :--------- | :------------- | :----------- | :---------------- | :-------------------- | :------------------ | :------------------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | No           | Forbidden         | Forbidden             | none                | [get-external-secondary-key-input.json](powerdns/get-external-secondary-key-input.json "open original schema") |

## get-external-secondary-key input Type

`object` ([get-external-secondary-key input](get-external-secondary-key-input.md))

# get-external-secondary-key input Properties

| Property                  | Type     | Required | Nullable       | Defined by                                                                                                                                                                                         |
| :------------------------ | :------- | :------- | :------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [id](#id)                 | `string` | Required | cannot be null | [get-external-secondary-key input](get-external-secondary-key-input-properties-id.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-input.json#/properties/id")                 |
| [public_key](#public_key) | `string` | Optional | cannot be null | [get-external-secondary-key input](get-external-secondary-key-input-properties-public_key.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-input.json#/properties/public_key") |

## id



`id`

* is required

* Type: `string`

* cannot be null

* defined in: [get-external-secondary-key input](get-external-secondary-key-input-properties-id.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-input.json#/properties/id")

### id Type

`string`

### id Constraints

**minimum length**: the minimum number of characters for this string is: `1`

## public_key

Base64 DER (SPKI) RSA-OAEP key of 2048 bits or more: the output comes back sealed for it

`public_key`

* is optional

* Type: `string`

* cannot be null

* defined in: [get-external-secondary-key input](get-external-secondary-key-input-properties-public_key.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-input.json#/properties/public_key")

### public_key Type

`string`

### public_key Constraints

**minimum length**: the minimum number of characters for this string is: `1`
