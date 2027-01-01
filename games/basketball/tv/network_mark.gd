class_name NetworkMark
extends RefCounted
## The logos of the TV networks. They are drawn in the engine, see BseNetworkMark. Here the playoff network has the Golden
## Ladder in it.


## The logo of a network from Networks, at a height in pixels. It stays sharp when drawn larger.
static func of(network: Dictionary, height: int) -> Texture2D:
	return BseNetworkMark.of(network, height, BasketballBug.new())
