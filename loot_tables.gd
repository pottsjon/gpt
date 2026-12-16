extends RefCounted

# Provisional economy. Only listed venues and fixture types can yield loot.
# Venue indices match Interior.TITLES. Each row uses the category order below.
#            Floppy, CD, USB, HDD, Laptop, Watch, Necklace, Ring, Document
const ITEM_IDS := [1,2,3,0,4,5,6,7,8]
const CREDITS := [10,15,40,80,250,120,180,150]
const DOCUMENT_WEIGHTS := [55,28,12,4,1]
const DOCUMENT_CREDITS := [20,60,150,400,1000]

const VENUES := {
	0: [["table"],            [6,14,14,4,2,14,9,12,25]],    # Ramen
	2: [["table","arcade"],   [5,20,12,3,2,16,12,15,15]],   # Bar
	3: [["desk","case"],      [4,6,12,6,13,13,9,10,27]],    # Hotel
	5: [["case","terminal"],  [6,9,18,3,2,17,11,18,16]],    # Laundry
	7: [["freight"],          [15,15,18,18,7,4,2,3,18]],    # Depot
	8: [["case","workbench"], [12,9,20,26,12,4,1,2,14]],    # Repair
	9: [["freight"],          [8,8,10,8,4,15,12,15,20]],     # Cargo
	10: [["terminal","monitor"],[5,6,21,22,17,5,2,2,20]],  # Augmentations
	11: [["display","case"],  [3,5,7,6,8,22,19,20,10]],     # Pawn
}

# Each specialty lists its relative weight by venue and its credit values.
# One price means ungraded. Five prices use the same grade odds as documents.
const SPECIAL_PERCENT := 60
const SPECIAL := {
	"Beer": [{0:20,2:26},[6,12,25,55,125]],
	"Wine": [{0:10,2:19},[18,38,95,230,560]],
	"Sake": [{0:25,2:10},[15,30,75,170,425]],
	"Whiskey": [{2:15},[22,50,120,290,710]],
	"Gin": [{2:10},[14,32,85,180,420]],
	"Drinking Glass": [{2:12},[3]],
	"Cocktail Shaker": [{2:8},[12]],
	"Credit Card": [{0:25},[15,45,100,260,650]],
	"Check": [{0:20},[10,40,130,380,950]],
	"Flux Console": [{11:15},[210]],
	"Nova Console": [{11:12},[310]],
	"Bit Arcade": [{11:10},[175]],
	"Orbit Pocket": [{11:17},[125]],
	"Pixel Fold": [{11:14},[160]],
	"Camera": [{11:19},[145]],
	"Camcorder": [{11:13},[225]],
	"Shirt": [{5:32},[5,14,36,90,230]],
	"Pants": [{5:26},[8,20,48,120,290]],
	"Shoes": [{5:24},[12,32,85,190,475]],
	"Hat": [{5:18},[4,12,30,75,200]],
	"Hammer": [{8:28},[28]],
	"Screwdriver": [{8:32},[14]],
	"Wrench": [{8:30},[35]],
	"Diagnostic Tablet": [{8:10},[365]],
	"Suitcase": [{3:24},[35,75,150,325,750]],
	"Map": [{3:28},[6,18,50,125,315]],
	"Diary": [{3:26},[12,34,85,210,525]],
	"Travel Itinerary": [{3:22},[8,25,70,180,470]],
	"Optic Implant": [{10:22},[85,160,310,625,1350]],
	"Neural Chip": [{10:25},[70,130,280,600,1250]],
	"Servo Hand": [{10:18},[110,220,440,850,1700]],
	"Spine Link": [{10:15},[130,260,520,990,2000]],
	"Audio Implant": [{10:20},[55,105,225,480,1050]],
}
static var names := ["Hard Drive","Floppy Disk","CD","Thumb Drive","Laptop","Watch","Necklace","Ring"]
static var grades := [-1,-1,-1,-1,-1,-1,-1,-1]
static var prices := []
static var pools := {}
static var weights := {}
static var cash_id: int

static func _static_init():
	for id in 8:
		prices.append(CREDITS[ITEM_IDS.find(id)])
	for rank in 5:
		names.append("Document")
		grades.append(rank)
		prices.append(DOCUMENT_CREDITS[rank])
	for title in SPECIAL:
		var entry: Array = SPECIAL[title]
		for venue in entry[0]:
			if not pools.has(venue):
				pools[venue] = []
				weights[venue] = []
			pools[venue].append(names.size())
			weights[venue].append(entry[0][venue])
		for rank in entry[1].size():
			names.append(title)
			grades.append(rank if entry[1].size()==5 else -1)
			prices.append(entry[1][rank])

	# Keep existing IDs stable. Cash is paid by the kiosk, never rolled.
	cash_id = names.size()
	names.append("Cash")
	grades.append(-1)
	prices.append(0)

static func credits(id: int) -> int:
	return prices[id]

static func roll(venue: int, rng: RandomNumberGenerator) -> int:
	if not VENUES.has(venue):
		return -1
	var id: int
	if pools.has(venue) and rng.randi_range(1,100)<=SPECIAL_PERCENT:
		id = pools[venue][rng.rand_weighted(PackedFloat32Array(weights[venue]))]
	else:
		id = ITEM_IDS[rng.rand_weighted(PackedFloat32Array(VENUES[venue][1]))]
	if grades[id]>=0:
		id += rng.rand_weighted(PackedFloat32Array(DOCUMENT_WEIGHTS))
	return id
