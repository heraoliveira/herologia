class_name InputContexts
extends RefCounted
## Pilha de contextos de entrada (ACE-008, ADR 0017). O topo da pilha decide quais ações valem.
## Quem abre um contexto (modo de construção, inventário, painel) o empilha com o próprio dono
## e o desempilha ao fechar: o contexto anterior volta sozinho, mesmo que outro tenha sido
## aberto e fechado no meio.

var _stack: Array[Dictionary] = []


func current() -> InputActions.Context:
	return _stack.back()["context"] if not _stack.is_empty() else InputActions.Context.WORLD


func push(context: InputActions.Context, owner: Object) -> void:
	pop(owner)
	_stack.append({"context": context, "owner": owner})


## Tira o contexto de um dono. Devolve se havia algum.
func pop(owner: Object) -> bool:
	for index: int in range(_stack.size() - 1, -1, -1):
		if _stack[index]["owner"] == owner:
			_stack.remove_at(index)
			return true
	return false


## Se este dono está no topo (só o topo responde a ações de fechar e cancelar).
func is_top(owner: Object) -> bool:
	return not _stack.is_empty() and _stack.back()["owner"] == owner


func is_modal() -> bool:
	return current() == InputActions.Context.MODAL


func allows(action: StringName) -> bool:
	return InputActions.allows(current(), action)


## Ações do contexto ativo que este evento aciona agora. Modificadores segurados (correr com
## Shift) não impedem as outras teclas: a comparação não é exata.
func pressed_actions(event: InputEvent) -> Array[StringName]:
	var result: Array[StringName] = []
	if event is InputEventMouseMotion or event.is_echo():
		return result
	for action: StringName in InputActions.actions_for(current()):
		if InputMap.has_action(action) and event.is_action_pressed(action, false, false):
			result.append(action)
	return result
