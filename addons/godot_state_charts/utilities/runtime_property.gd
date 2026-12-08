@tool
## Builds property list entries which show runtime values in the Remote inspector. These are
## read-only and are never stored in scene files.


## Returns the entry which starts the "Runtime State" group.
static func group() -> Dictionary:
	return {
		"name": "Runtime State",
		"type": TYPE_NIL,
		"usage": PROPERTY_USAGE_GROUP
	}


## Returns the entry for the member variable with the given name.
static func entry(name:StringName, type:Variant.Type) -> Dictionary:
	return {
		"name": name,
		"type": type,
		"usage": PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY
	}
