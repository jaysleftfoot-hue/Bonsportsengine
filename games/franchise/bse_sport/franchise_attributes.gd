class_name FranchiseAttributes
extends RefCounted
## Baseball and football players as the engine reads them. Every rating stays under its own name, from 25 to 99, as it is
## stored. Height is in inches and weight in pounds.


static func of(man: Man) -> BseAttributes:
	var values := {}
	var scales := {}
	for key: String in man.ratings:
		values[key] = man.ratings[key]
		scales[key] = [25, 99]
	for key: String in ["height", "weight"]:
		values[key] = man.get(key)
		scales[key] = {"height": [64, 84], "weight": [150, 380]}[key]
	return BseAttributes.new(man.id, man.full(), man.place, values, scales)
