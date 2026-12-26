--!strict
-- Scene1Types: 상가 간판·파사드·단지/학교 명판 공용 타입 단일 진실 공급원 (ENGINEERING.md Domain A).

export type SignKind =
	"channel"
	| "lightbox"
	| "projecting"
	| "window_lettering"
	| "banner"
	| "awning_text"
	| "nameplate"
	| "standing"

export type FaceSide = "front" | "back" | "east" | "west" | "corner"

export type WindowTreatment =
	"open_display"
	| "warm_cafe"
	| "academy_bright"
	| "curtain_sheer"
	| "frosted_lower"
	| "posters_rental"
	| "shutter_closed"
	| "neutral_curtain"

export type OutsideGood =
	"wooden_deck"
	| "potted_plants"
	| "a_stand"
	| "baskets"
	| "cones"
	| "sign_ball"

export type HeroTier = "hero_five" | "hero_secondary" | "scene1_standard" | "district_auto"

export type SignSpec = {
	floor: number, -- 1, 2, 3
	face: FaceSide,
	slot: number?, -- 1..slotCount (viewer left-to-right)
	slotCount: number?,
	widthFrac: number?, -- 0.1..0.96 of wall width
	offsetXFrac: number?, -- -0.45..0.45 viewer-space center offset
	heightM: number?, -- override height in metres
	yOffsetM: number?, -- fine vertical tweak in metres
	text: string,
	subText: string?,
	redactedPhoneLine: boolean?, -- 실물에 전화번호가 있던 자리: 읽을 수 없는 같은 크기·색 가로선으로 표현
	kind: SignKind,
	bg: Color3,
	fg: Color3,
	accent: Color3?,
	nightLit: boolean,
	cornerSide: ("left" | "right")?, -- for projecting corner signs
	panels: { string }?, -- for multi-pane window_lettering (e.g. {"미","래","엔","영","어"})
}

export type AwningSpec = {
	present: boolean,
	color: Color3,
	striped: boolean?,
	stripeColor: Color3?,
	projectionM: number?,
	spanFrac: number?,
	offsetXFrac: number?,
	text: string?,
	textColor: Color3?,
}

export type ShopfrontProfile = {
	id: string,
	address: string,
	heroTier: HeroTier,
	verified: boolean,
	noSign: boolean,
	streetFaces: { FaceSide },
	signs: { SignSpec },
	awning: AwningSpec?,
	windowTreatment: WindowTreatment,
	interiorMood: string?,
	outsideGoods: { OutsideGood },
	yellowRightWindow: boolean?, -- 강남1길 83 실측: 우측 노란 창틀
	archLeftWindow: boolean?, -- 강남1길 83 실측: 좌측 아치형 창틀
	rentalPosters: { string }?, -- 1층 유리 안쪽 안내 포스터(로고·전화번호 없음)
	standingText: string?, -- 입간판 텍스트(확인된 업종 일반 문구만)
}

export type BuildingCtx = {
	ox: number,
	oz: number,
	width: number,
	depth: number,
	floors: number,
	floorHeight: number,
	totalHeight: number,
	facing: "south" | "north",
	detailLevel: number,
	hash: number,
	hasMainSign: boolean,
	isVerified: boolean,
	signBg: Color3,
	isShop: boolean?,
	piloti: boolean?,
	hasInterior: boolean?,
}

export type ValidationIssue = {
	id: string,
	field: string,
	severity: "error" | "warning",
	message: string,
}

export type BoundsCheck = {
	ok: boolean,
	clampedWidth: number,
	clampedOffsetU: number,
	clampedY: number,
	clampedHeight: number,
}

export type CleanupHandle = {
	Cleanup: (self: CleanupHandle) -> (),
}

return {}
