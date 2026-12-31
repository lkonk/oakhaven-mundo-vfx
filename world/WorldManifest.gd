class_name WorldManifest
extends Resource
## O registo do mundo ativo: semente, medidas, cena de entrada e onde se chega. O ficheiro é `res://world/manifest.tres`.
## Os blocos (chunks) contam-se a partir da zona inicial: `chunk_0_0` é a ilha onde a jornada começa;
## os outros têm número positivo para leste e sul, negativo para oeste e norte.

const FICHEIRO := "res://world/manifest.tres"
static var _atual: WorldManifest

@export var world_id := WorldModeConfig.ACTIVE_WORLD_ID
@export var world_seed := WorldModeConfig.ACTIVE_SEED
@export var world_size_m := WorldModeConfig.WORLD_SIZE_M
@export var chunk_size_m := 256.0
## Canto noroeste de `chunk_0_0`, em metros do mundo (x, z).
@export var chunk_origin := Vector2(-448.0, -320.0)
@export var entry_scene_path := WorldModeConfig.ENTRY_SCENE_PATH
## Ligado, uma jornada nova começa sempre em `spawn_transform`, e não na última cidade.
@export var entry_scene_override := true
@export var spawn_transform := Transform3D(Basis(Vector3.UP, PI), Vector3(-338.0, 0.6, -288.0))
## O lugar (data/lugares.json) onde a jornada começa.
@export var spawn_place := "desembarque"
## Planos da câmera de abertura: [de, até, olha de, olha até, segundos, campo de vista].
@export var opening_shots: Array[Array] = []


static func atual() -> WorldManifest:
	if _atual == null:
		_atual = load(FICHEIRO) if ResourceLoader.exists(FICHEIRO) else WorldManifest.new()
	return _atual


## O bloco onde cai este ponto do mundo.
func chunk_de(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - chunk_origin.x) / chunk_size_m), floori((p.z - chunk_origin.y) / chunk_size_m))


## O retângulo do bloco, em metros do mundo.
func area_de(k: Vector2i) -> Rect2:
	return Rect2(chunk_origin + Vector2(k) * chunk_size_m, Vector2.ONE * chunk_size_m)


static func nome_de(k: Vector2i) -> String:
	return "chunk_%d_%d" % [k.x, k.y]


## O que está errado neste manifesto. Lista vazia = pode usar-se.
func confere() -> PackedStringArray:
	var r := PackedStringArray()
	if world_id != WorldModeConfig.ACTIVE_WORLD_ID:
		r.append("world_id é %s e devia ser %s" % [world_id, WorldModeConfig.ACTIVE_WORLD_ID])
	if world_seed != WorldModeConfig.ACTIVE_SEED:
		r.append("world_seed diferente do ativo")
	if WorldModeConfig.deprecated(entry_scene_path) or not ResourceLoader.exists(entry_scene_path):
		r.append("entry_scene_path inválido: " + entry_scene_path)
	if chunk_de(spawn_transform.origin) != Vector2i.ZERO:
		r.append("a chegada está fora de chunk_0_0")
	if LugaresCalcada.de(spawn_place).is_empty():
		r.append("não há lugar " + spawn_place)
	return r
