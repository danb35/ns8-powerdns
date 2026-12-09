# key Schema

```txt
http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/0/properties/key
```



| Abstract            | Extensible | Status         | Identifiable | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                                       |
| :------------------ | :--------- | :------------- | :----------- | :---------------- | :-------------------- | :------------------ | :--------------------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | No           | Forbidden         | Forbidden             | none                | [update-external-secondary-output.json\*](powerdns/update-external-secondary-output.json "open original schema") |

## key Type

`object` ([Details](update-external-secondary-output-oneof-0-properties-key.md))

# key Properties

| Property                | Type     | Required | Nullable       | Defined by                                                                                                                                                                                                                                     |
| :---------------------- | :------- | :------- | :------------- | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [key_name](#key_name)   | `string` | Required | cannot be null | [update-external-secondary output](update-external-secondary-output-oneof-0-properties-key-properties-key_name.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/0/properties/key/properties/key_name")   |
| [algorithm](#algorithm) | `string` | Required | cannot be null | [update-external-secondary output](update-external-secondary-output-oneof-0-properties-key-properties-algorithm.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/0/properties/key/properties/algorithm") |
| [secret](#secret)       | `string` | Required | cannot be null | [update-external-secondary output](update-external-secondary-output-oneof-0-properties-key-properties-secret.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/0/properties/key/properties/secret")       |

## key_name



`key_name`

* is required

* Type: `string`

* cannot be null

* defined in: [update-external-secondary output](update-external-secondary-output-oneof-0-properties-key-properties-key_name.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/0/properties/key/properties/key_name")

### key_name Type

`string`

## algorithm



`algorithm`

* is required

* Type: `string`

* cannot be null

* defined in: [update-external-secondary output](update-external-secondary-output-oneof-0-properties-key-properties-algorithm.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/0/properties/key/properties/algorithm")

### algorithm Type

`string`

## secret



`secret`

* is required

* Type: `string`

* cannot be null

* defined in: [update-external-secondary output](update-external-secondary-output-oneof-0-properties-key-properties-secret.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/0/properties/key/properties/secret")

### secret Type

`string`
