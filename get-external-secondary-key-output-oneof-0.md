# Untitled object in get-external-secondary-key output Schema

```txt
http://schema.nethserver.org/powerdns/get-external-secondary-key-output.json#/oneOf/0
```



| Abstract            | Extensible | Status         | Identifiable | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                                         |
| :------------------ | :--------- | :------------- | :----------- | :---------------- | :-------------------- | :------------------ | :----------------------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | No           | Forbidden         | Forbidden             | none                | [get-external-secondary-key-output.json\*](powerdns/get-external-secondary-key-output.json "open original schema") |

## 0 Type

`object` ([Details](get-external-secondary-key-output-oneof-0.md))

# 0 Properties

| Property                | Type     | Required | Nullable       | Defined by                                                                                                                                                                                                          |
| :---------------------- | :------- | :------- | :------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| [key_name](#key_name)   | `string` | Required | cannot be null | [get-external-secondary-key output](get-external-secondary-key-output-oneof-0-properties-key_name.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-output.json#/oneOf/0/properties/key_name")   |
| [algorithm](#algorithm) | `string` | Required | cannot be null | [get-external-secondary-key output](get-external-secondary-key-output-oneof-0-properties-algorithm.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-output.json#/oneOf/0/properties/algorithm") |
| [secret](#secret)       | `string` | Required | cannot be null | [get-external-secondary-key output](get-external-secondary-key-output-oneof-0-properties-secret.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-output.json#/oneOf/0/properties/secret")       |

## key_name



`key_name`

* is required

* Type: `string`

* cannot be null

* defined in: [get-external-secondary-key output](get-external-secondary-key-output-oneof-0-properties-key_name.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-output.json#/oneOf/0/properties/key_name")

### key_name Type

`string`

## algorithm



`algorithm`

* is required

* Type: `string`

* cannot be null

* defined in: [get-external-secondary-key output](get-external-secondary-key-output-oneof-0-properties-algorithm.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-output.json#/oneOf/0/properties/algorithm")

### algorithm Type

`string`

## secret



`secret`

* is required

* Type: `string`

* cannot be null

* defined in: [get-external-secondary-key output](get-external-secondary-key-output-oneof-0-properties-secret.md "http://schema.nethserver.org/powerdns/get-external-secondary-key-output.json#/oneOf/0/properties/secret")

### secret Type

`string`
