--!strict
-- Shared architectural facade and apartment complex data types (Domain A).
-- Consumed by Data/Scene1Facades, Data/ApartmentComplexes, Data/Scene1FacadesValidator,
-- Kits/Shophouse, Kits/Apartment, Kits/BalconyKit, and Details/KitFacade.

export type WindowProfile = {
	style: string,
	columns: number,
	windowWidth: number,
	windowHeight: number,
	frameColour: Color3,
	glassTint: Color3,
	hasTransom: boolean,
	hasGrille: boolean,
	recess: number,
}

export type BalconyProfile = {
	present: boolean,
	floors: { number },
	railing: string,
	side: string,
}

export type StairwellProfile = {
	present: boolean,
	position: string,
	glazed: boolean,
	glassTint: Color3?,
}

export type RoofProfile = {
	type: string,
	parapetHeight: number,
	copingColour: Color3,
	stairhouse: boolean,
	pitchedMaterial: string?,
	roofColour: Color3,
	pitchDeg: number?,
}

export type FacadeProfile = {
	id: string,
	name: string,
	hero: boolean,
	cladding: string,
	groundCladding: string,
	colour: Color3,
	groundColour: Color3,
	trimColour: Color3,
	frameColour: Color3,
	parapetColour: Color3,
	copingColour: Color3,
	panelJoints: boolean,
	storeys: number,
	age: string,
	weathering: number,
	verified: boolean,
	windowLayout: WindowProfile,
	balcony: BalconyProfile,
	stairwell: StairwellProfile,
	roof: RoofProfile,
	pilotiSide: string?,
	entranceSide: string,
	entranceRecess: number,
	entranceStairs: boolean,
	acUnits: number,
	gasMeter: boolean,
	pipes: boolean,
}

export type GableTheme = {
	name: string,
	stripe: Color3,
	edgeAccent: Color3?,
	motto: string,
	mottoText: Color3,
}

export type ApartmentRoofStyle =
	"flat_parapet"
	| "gable_pediment"
	| "pitched_slate"
	| "pitched_warm"
	| "stepped_crown"
	| "flat_institutional"

export type ApartmentGableStyle = "plain" | "outer_corner_strip" | "legacy_stripe"

export type ApartmentLowerBaseStyle = "smooth_concrete" | "granite_panel"

export type ApartmentBuildingType = "apartment" | "school" | "commercial" | "officetel"

export type ApartmentWall = "east" | "west" | "north" | "south"

export type ApartmentBrandMark = {
	wall: ApartmentWall,
	text: string,
	yFrac: number,
	letterHeightM: number,
	textColour: Color3,
	direction: "horizontal" | "vertical",
	verified: boolean,
	panel: { colour: Color3, fromFrac: number, toFrac: number }?,
}

export type ApartmentDongMark = {
	wall: ApartmentWall,
	text: string,
	yFrac: number,
	letterHeightM: number,
	textColour: Color3,
	align: "left" | "center" | "right",
	verified: boolean,
}

export type ApartmentMottoMark = {
	wall: ApartmentWall,
	text: string,
	yFrac: number,
	letterHeightM: number,
	textColour: Color3,
	direction: "horizontal" | "vertical",
	verified: boolean,
}

export type ApartmentEntranceMonument = {
	gateName: string,
	anchorDongId: string,
	text: string,
	subText: string,
	monumentX: number,
	monumentZ: number,
	monumentYawDeg: number,
	stoneColour: Color3,
	textColour: Color3,
	verified: boolean,
}

export type ApartmentComplexProfile = {
	key: string,
	brandText: string,
	brandColor: Color3,
	buildingType: ApartmentBuildingType,
	bodyColor: Color3,
	trimColor: Color3,
	podiumColor: Color3,
	podiumFloors: number,
	accentBandColor: Color3,
	secondaryAccentColor: Color3,
	sashColor: Color3,
	glassColor: Color3,
	louverColor: Color3,
	roofStyle: ApartmentRoofStyle,
	roofColor: Color3,
	copingColor: Color3?,
	parapetAccentBand: Color3?,
	lowerBaseStyle: ApartmentLowerBaseStyle?,
	hasFrontAccentBands: boolean?,
	gableStyle: ApartmentGableStyle?,
	acDensity: number?,
	panesPerBay: number?,
	farLeanLod: boolean?,
	gableThemes: { GableTheme },
	balconyKind: "expanded" | "open",
	openBayRatio: number,
	mainEntrance: ApartmentEntranceMonument?,
	verified: boolean,
	sourceNote: string,
}

export type ApartmentDongOverride = {
	id: string,
	complexKey: string,
	dongNumber: string,
	floors: number?,
	units: number?,
	gableThemeIdx: number?,
	brandWalls: { ApartmentBrandMark }?,
	dongMarks: { ApartmentDongMark }?,
	motto: ApartmentMottoMark?,
	verified: boolean,
}

export type ValidationIssue = {
	id: string,
	field: string,
	message: string,
}

export type ValidationResult = {
	ok: boolean,
	checked: number,
	errors: { ValidationIssue },
}

return {}
