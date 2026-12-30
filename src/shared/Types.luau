--!strict
export type Phase = "Lobby" | "Queued" | "Preparing" | "Drawing" | "Finalizing" | "Reveal" | "Closed"
export type Region = { x: number, y: number, w: number, h: number, label: string }
export type Rights = { fine: boolean, paint: boolean }
export type Point = { x: number, y: number }
export type Command = {
	kind: string,
	points: { number }?,
	tool: string?,
	size: number?,
	color: number?,
	alpha: number?,
	op: string?,
	index: number?,
}
export type Match = {
	id: string,
	mode: number,
	state: Phase,
	topicId: number,
	deadline: number,
	participants: { number },
	regions: { [number]: number },
}
export type Art = {
	id: string,
	topicId: number,
	mode: number,
	created: number,
	participants: { number },
	pixels: string,
	review: string,
	bots: boolean?,
}
export type Profile = {
	version: number,
	coins: number,
	unlockedCosmetics: { [string]: boolean },
	grants: { [string]: boolean },
	equipped: { [string]: string },
	stats: { completed: number, squad: number },
	blocked: { [string]: boolean },
	works: { Art },
}
return {}
