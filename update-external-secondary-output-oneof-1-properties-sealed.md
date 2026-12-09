# sealed Schema

```txt
http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/1/properties/sealed
```



| Abstract            | Extensible | Status         | Identifiable | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                                       |
| :------------------ | :--------- | :------------- | :----------- | :---------------- | :-------------------- | :------------------ | :--------------------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | No           | Forbidden         | Forbidden             | none                | [update-external-secondary-output.json\*](powerdns/update-external-secondary-output.json "open original schema") |

## sealed Type

`object` ([Details](update-external-secondary-output-oneof-1-properties-sealed.md))

# sealed Properties

| Property      | Type     | Required | Nullable       | Defined by                                                                                                                                                                                                                                 |
| :------------ | :------- | :------- | :------------- | :----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [key](#key)   | `string` | Required | cannot be null | [update-external-secondary output](update-external-secondary-output-oneof-1-properties-sealed-properties-key.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/1/properties/sealed/properties/key")   |
| [iv](#iv)     | `string` | Required | cannot be null | [update-external-secondary output](update-external-secondary-output-oneof-1-properties-sealed-properties-iv.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/1/properties/sealed/properties/iv")     |
| [data](#data) | `string` | Required | cannot be null | [update-external-secondary output](update-external-secondary-output-oneof-1-properties-sealed-properties-data.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/1/properties/sealed/properties/data") |

## key

AES-256 key wrapped with RSA-OAEP SHA-256

`key`

* is required

* Type: `string`

* cannot be null

* defined in: [update-external-secondary output](update-external-secondary-output-oneof-1-properties-sealed-properties-key.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/1/properties/sealed/properties/key")

### key Type

`string`

## iv

AES-GCM nonce

`iv`

* is required

* Type: `string`

* cannot be null

* defined in: [update-external-secondary output](update-external-secondary-output-oneof-1-properties-sealed-properties-iv.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/1/properties/sealed/properties/iv")

### iv Type

`string`

## data

The output's JSON, encrypted with AES-GCM

`data`

* is required

* Type: `string`

* cannot be null

* defined in: [update-external-secondary output](update-external-secondary-output-oneof-1-properties-sealed-properties-data.md "http://schema.nethserver.org/powerdns/update-external-secondary-output.json#/oneOf/1/properties/sealed/properties/data")

### data Type

`string`
