class_name InstanceId
extends RefCounted
## Gera identificadores únicos de instância: 32 caracteres hexadecimais (GER-003, ADR 0004).

const BYTES := 16
const LENGTH := BYTES * 2

static var _crypto := Crypto.new()


static func generate() -> String:
	return _crypto.generate_random_bytes(BYTES).hex_encode()


static func is_valid(value: String) -> bool:
	if value.length() != LENGTH:
		return false
	for character: String in value:
		if not "0123456789abcdef".contains(character):
			return false
	return true
