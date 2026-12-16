# Untitled object in get-provider-config output Schema

```txt
http://schema.nethserver.org/powerdns/get-provider-config-output.json#/oneOf/0
```



| Abstract            | Extensible | Status         | Identifiable | Custom Properties | Additional Properties | Access Restrictions | Defined In                                                                                           |
| :------------------ | :--------- | :------------- | :----------- | :---------------- | :-------------------- | :------------------ | :--------------------------------------------------------------------------------------------------- |
| Can be instantiated | No         | Unknown status | No           | Forbidden         | Forbidden             | none                | [get-provider-config-output.json\*](powerdns/get-provider-config-output.json "open original schema") |

## 0 Type

`object` ([Details](get-provider-config-output-oneof-0.md))

# 0 Properties

| Property              | Type     | Required | Nullable       | Defined by                                                                                                                                                                                   |
| :-------------------- | :------- | :------- | :------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [provider](#provider) | `string` | Required | cannot be null | [get-provider-config output](get-provider-config-output-oneof-0-properties-provider.md "http://schema.nethserver.org/powerdns/get-provider-config-output.json#/oneOf/0/properties/provider") |
| [fields](#fields)     | `object` | Required | cannot be null | [get-provider-config output](get-provider-config-output-oneof-0-properties-fields.md "http://schema.nethserver.org/powerdns/get-provider-config-output.json#/oneOf/0/properties/fields")     |
| [zones](#zones)       | `array`  | Required | cannot be null | [get-provider-config output](get-provider-config-output-oneof-0-properties-zones.md "http://schema.nethserver.org/powerdns/get-provider-config-output.json#/oneOf/0/properties/zones")       |

## provider



`provider`

* is required

* Type: `string`

* cannot be null

* defined in: [get-provider-config output](get-provider-config-output-oneof-0-properties-provider.md "http://schema.nethserver.org/powerdns/get-provider-config-output.json#/oneOf/0/properties/provider")

### provider Type

`string`

### provider Constraints

**enum**: the value of this property must be equal to one of the following values:

| Value        | Explanation |    |    |
| :----------- | :---------- | :- | :- |
| `"powerdns"` |             |

## fields



`fields`

* is required

* Type: `object` ([Details](get-provider-config-output-oneof-0-properties-fields.md))

* cannot be null

* defined in: [get-provider-config output](get-provider-config-output-oneof-0-properties-fields.md "http://schema.nethserver.org/powerdns/get-provider-config-output.json#/oneOf/0/properties/fields")

### fields Type

`object` ([Details](get-provider-config-output-oneof-0-properties-fields.md))

## zones



`zones`

* is required

* Type: `string[]`

* cannot be null

* defined in: [get-provider-config output](get-provider-config-output-oneof-0-properties-zones.md "http://schema.nethserver.org/powerdns/get-provider-config-output.json#/oneOf/0/properties/zones")

### zones Type

`string[]`
