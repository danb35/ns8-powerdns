# public_key Schema

```txt
http://schema.nethserver.org/powerdns/get-external-secondary-key-input.json#/properties/public_key
```

Base64 DER (SPKI) RSA-OAEP key of 2048 bits or more: the output comes back sealed for it

| Abstract            | Extensible | Status         | Identifiable            | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                                       |
| :------------------ | :--------- | :------------- | :---------------------- | :---------------- | :-------------------- | :------------------ | :--------------------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | Unknown identifiability | Forbidden         | Allowed               | none                | [get-external-secondary-key-input.json\*](powerdns/get-external-secondary-key-input.json "open original schema") |

## public_key Type

`string`

## public_key Constraints

**minimum length**: the minimum number of characters for this string is: `1`
