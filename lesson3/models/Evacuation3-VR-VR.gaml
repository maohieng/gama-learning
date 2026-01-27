model Evacuation3_model_VR_model_VR

import "Evacuation3.gaml"

species unity_linker parent: abstract_unity_linker {
	string player_species <- string(unity_player);
	int max_num_players  <- 2;
	int min_num_players  <- 1;
	unity_property up_default;
	unity_property up_Player0;
	unity_property up_Player1;
	unity_property up_inhabitant;
	list<point> init_locations <- define_init_locations();

	list<point> define_init_locations {
		return [{50.0,50.0,0.0},{50.0,50.0,0.0}];
	}


	init {
		do define_properties;
		player_unity_properties <- [up_Player0,up_Player1];
	}
	action define_properties {
		unity_aspect default_aspect <- geometry_aspect(1.0,#gray,precision);
		up_default <- geometry_properties("default","inhabitant",default_aspect,#no_interaction,false);
		unity_properties << up_default;


		unity_aspect Player0_aspect <- geometry_aspect(2.0,rgb (255, 38, 0, 255),precision);
		up_Player0 <- geometry_properties("Player0","player0",Player0_aspect,#no_interaction,false);
		unity_properties << up_Player0;


		unity_aspect Player1_aspect <- geometry_aspect(1.0,rgb (255, 64, 255, 255),precision);
		up_Player1 <- geometry_properties("Player1","player1",Player1_aspect,#no_interaction,false);
		unity_properties << up_Player1;


		unity_aspect inhabitant_aspect <- prefab_aspect("Prefabs/Visual Prefabs/City/Vehicles/Car",1.0,1.1,-1.0,-90.0,precision);
		up_inhabitant <- geometry_properties("inhabitant","inhabitant",inhabitant_aspect,#no_interaction,false);
		unity_properties << up_inhabitant;


	}
	reflex send_geometries {
		do add_geometries_to_send(inhabitant,up_inhabitant);
	}
}

species unity_player parent: abstract_unity_player{
	float player_size <- 1.0;
	rgb color <- #red;
	float cone_distance <- 10.0 * player_size;
	float cone_amplitude <- 90.0;
	float player_rotation <- 90.0;
	bool to_display <- true;
	float z_offset <- 2.0;
	aspect default {
		if to_display {
			if selected {
				 draw circle(player_size) at: location + {0, 0, z_offset} color: rgb(#blue, 0.5);
			}
			draw circle(player_size/2.0) at: location + {0, 0, z_offset} color: color ;
			draw player_perception_cone() color: rgb(color, 0.5);
		}
	}
}

experiment vr_xp parent:"exp" autorun: false type: unity {
	float minimum_cycle_duration <- 0.1;
	string unity_linker_species <- string(unity_linker);
	list<string> displays_to_hide <- ["ui","Number of Evacuated","Number of Perceived","Number of Killed","ui","Number of Evacuated","Number of Perceived","Number of Killed"];
	float t_ref;

	action create_player(string id) {
		ask unity_linker {
			do create_player(id);
		}
	}

	action remove_player(string id_input) {
		if (not empty(unity_player)) {
			ask first(unity_player where (each.name = id_input)) {
				do die;
			}
		}
	}

	output {
		 display ui_VR parent:ui{
			 species unity_player;
			 event #mouse_down{
				 float t <- gama.machine_time;
				 if (t - t_ref) > 500 {
					 ask unity_linker {
						 move_player_event <- true;
					 }
					 t_ref <- t;
				 }
			 }
		 }
	}
}
