class_name StoreWalk
extends Node

## 店内の立ち位置(#58)。設計書 §3 Phase 3「店内移動」の最初の一歩。
##
## 立ち位置は 5 つ。台の前 / メダル貸機の前 / 受付(計数機)の前 / メダル競馬の前(#88) / 店の外の職場。
## 自由に歩き回る形にはしていない。A / D が台への投入に使われていて、
## 移動のキーと被るため。行き先を選ぶと、そこまで歩いていく(視点が移る)。
##
## 着いた・離れたを合図で出すだけで、画面の開閉や視点の移動は main.gd がつなぐ。
## 台を増やしたら、ここに立ち位置を足す。
##
## 働く(WorkPanel)は店の外。店とは別の場所(WorkSite)へ出かける(#82)。

## 着いた。
signal arrived(spot: int)
## 離れた。
signal left(spot: int)
## 島の隣の席へ移りたい(#60)。step は -1 が左、+1 が右。
signal seat_requested(step: int)

enum Spot { MACHINE, LENDER, COUNTER, WORK, RACE }

## 貸機の前へ。今までの「貸機の画面を開く」キーと同じにしてある。
const LENDER_KEY := KEY_B
## 受付の前へ。今までの「受付の画面を開く」キーと同じ。
const COUNTER_KEY := KEY_C
## 職場へ(#82)。今までの「働く画面を開く」キーと同じ。
const WORK_KEY := KEY_J
## メダル競馬の筐体の前へ(#88)。H は horse の H。
const RACE_KEY := KEY_H

## 島の左隣 / 右隣の席へ。A / D(投入)のすぐ隣。
const SEAT_LEFT_KEY := KEY_Q
const SEAT_RIGHT_KEY := KEY_E

var current := Spot.MACHINE


func walk_to(spot: int) -> void:
	if spot == current:
		return
	var previous := current
	current = spot
	left.emit(previous)
	arrived.emit(current)


## その機械の前に立っているなら、台の前へ戻る。画面を閉じた時に呼ぶ。
## 別の場所へ歩き出して画面が閉じた時は、もうそこにいないので何もしない。
func step_back_from(spot: int) -> void:
	if current == spot:
		walk_to(Spot.MACHINE)


## 店の外か。店の外とのあいだは歩いて見せず、視点を切り替える。
static func is_outside(spot: int) -> bool:
	return spot == Spot.WORK


## 台の前にいるか。台への投入はここでしか受け付けない。
func at_machine() -> bool:
	return current == Spot.MACHINE


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		LENDER_KEY:
			walk_to(Spot.MACHINE if current == Spot.LENDER else Spot.LENDER)
		COUNTER_KEY:
			walk_to(Spot.MACHINE if current == Spot.COUNTER else Spot.COUNTER)
		WORK_KEY:
			walk_to(Spot.MACHINE if current == Spot.WORK else Spot.WORK)
		RACE_KEY:
			walk_to(Spot.MACHINE if current == Spot.RACE else Spot.RACE)
		KEY_ESCAPE:
			walk_to(Spot.MACHINE)
		SEAT_LEFT_KEY, SEAT_RIGHT_KEY:
			# 席は台の前からしか替えられない。
			if at_machine():
				seat_requested.emit(-1 if event.keycode == SEAT_LEFT_KEY else 1)
