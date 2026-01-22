/***
* Name: EscapeTrainingBasic
* Author: roiarthurb
* Description: 
* Tags: Tag1, Tag2, TagN
***/

model EscapeTrainingBasic

global {
			
	float step <- 10#sec;

	int nb_of_people <- 1000;
	float min_perception_distance <- 50.0;
	float max_perception_distance <- 500.0;
	
	int casualties;

	file water_body <- file("../includes/sea_environment.shp");
	file evac_points <- file("../includes/evacuation_environment.shp");
	file road_file <- file("../includes/road_environment.shp");
	file buildings <- file("../includes/building_environment.shp");
	
	geometry shape <- envelope(envelope(road_file)+envelope(water_body));
	 
	graph<geometry, geometry> road_network;
	map<road,float> road_weights;
	
	float time_before_hazard <- 15#mn;
	int nb_stages <- 8;
	
	string the_alert_strategy <- "DEFAULT" among:["STAGED","SPATIAL","DEFAULT"];
	
	init {
		create hazard from:water_body;
		create evacuation_point from:evac_points;
		
		create road from:road_file;
		create building from:buildings;

		create inhabitant number:nb_of_people {
			safety_point <- any(evacuation_point);
			location <- any_location_in(one_of(building));
		}
		
		create crisis_manager;
		
		road_network <- as_edge_graph(road);
		road_weights <- road as_map (each::each.shape.perimeter);
	}
	reflex stop_simu when:empty(inhabitant){
		do pause;
	}
}

species hazard {
	
	float speed <- 0.2#km/#h;
	date catastrophe_date;
	
	init {
		catastrophe_date <- current_date + time_before_hazard;
	}

	reflex expand when:catastrophe_date < current_date {
		shape <- shape + (speed * step);
		
		  ask inhabitant overlapping self {
		  	casualties <- casualties + 1; 
		  	do die;
		  }
	}
	
	aspect default {
		draw shape color:#blue;
	}
}

species inhabitant skills:[moving] {
	evacuation_point safety_point;
	
	bool alerted <- false;

	/*
	 * Redifined by the "crisis_manager" specie
	 *  
	float perception_dist <- rnd(min_perception_distance, max_perception_distance);
	
	reflex perceive_hazard when: not alerted {
		alerted <- not empty (hazard at_distance perception_dist);
	}
	 */

	reflex evacuate when: alerted {
		do goto target:safety_point on: road_network move_weights: road_weights;
		
		if (current_edge != nil){
			road the_current_road <- road(current_edge);  
			the_current_road.nb_users <- the_current_road.nb_users + 1;
		} 
		
		if(location distance_to safety_point.location < 2#m){ 
			ask safety_point {do evacuate_inhabitant(); }
			do die;
		}
	}

	aspect default {
		draw circle(1#m) color: alerted ? #red : #blue;
	}

}
species crisis_manager {
	float alert_range;
	float time_after_last_stage <- 5#mn;
	
	int nb_per_stage;
	
	geometry slice;
	float slice_height;

	init {
		alert_range <- (time_before_hazard - time_after_last_stage) / nb_stages;
		
		int modulo_stage <- length(inhabitant) mod nb_stages; 
		nb_per_stage <- int(length(inhabitant) / nb_stages + modulo_stage);
		
		slice <- line({0,world.shape.height},{world.shape.width,world.shape.height});
		slice_height <- world.shape.height / nb_stages;
	}

	bool alert_conditional {
		if (the_alert_strategy = "STAGED" or the_alert_strategy = "SPATIAL"){
			return cycle = 0 or every(alert_range);
		}else{
			return cycle = 0;
		}
	}

	list<inhabitant> alert_target {
		switch the_alert_strategy {
			match "STAGED" {
				return nb_per_stage among (inhabitant where (each.alerted = false));
			}
			match "SPATIAL" {
				slice <- slice + slice_height;
				return inhabitant overlapping slice;
			}
			default {
				return list(inhabitant);
			}
		}
	}

	reflex send_alert when: alert_conditional() {
		ask alert_target() { self.alerted <- true; }
	}

}

species evacuation_point {
	int count_exit <- 0;
 
 	action evacuate_inhabitant {
 		count_exit <- count_exit + 1;
 	}

	aspect default {
		draw circle(1#m+19#m*count_exit/nb_of_people) color:#green;
	}
}

species road {
	int nb_users;
	int capacity <- int(shape.perimeter*8);
	
	float speed_coeff;
	 
	reflex update_weights {
		speed_coeff <- exp(-nb_users/capacity);
		road_weights[self] <- shape.perimeter / speed_coeff;
		nb_users <- 0;
	}
 
	aspect default {
		draw shape width: 4#m-(3*speed_coeff)#m color:rgb(55+200*nb_users/shape.perimeter,0,0);
	}
}

species building {
	aspect default {
		draw shape color: #gray border: #black;
	}
}

experiment my_experiment {
	 
	parameter "Alert Strategy" var:the_alert_strategy;
	
	output {
		display my_display type: 3d { 			
			species hazard;
			species road;
			species evacuation_point;
			species building;
			species inhabitant;
		}
		monitor number_of_casualties value:casualties;
	}
}
