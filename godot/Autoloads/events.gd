extends Node

@warning_ignore_start("unused_signal")
signal start_fishing

signal start_interaction(npc: NPC.NPCData)
signal toggle_interacton_range(b: bool)
signal catch_fish(f: Fish.FishType)
signal end_arranging_inventory
signal clear_inventory
