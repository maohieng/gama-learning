/**
* Name: HiengEvacuation1
* Based on the internal empty template. 
* Author: maohieng
* Tags: 
*/


model HiengEvacuation1

/* Insert your model definition here */

global {
	
	shape_file road_environment0_shape_file <- shape_file("../includes/road_environment.shp");

	shape_file building_environment0_shape_file <- shape_file("../includes/building_environment.shp");

	shape_file sea_environment0_shape_file <- shape_file("../includes/sea_environment.shp");

	shape_file evacuation_environment0_shape_file <- shape_file("../includes/evacuation_environment.shp");

	geometry shape <- envelope(
		sea_environment0_shape_file, 
		evacuation_environment0_shape_file, 
		road_environment0_shape_file, 
		building_environment0_shape_file
	);
	
	graph road_network;
	
	float step <- 10 #sec;
	
	float min_perception_distance <- 50.0;
	float max_perception_distance <- 500.0;
	
	int initial_inhabitant_number <- 100;
	
	int number_perceiving_people <- 0;
	int number_evacuated_people <- 0 update: sum(evacuation_point accumulate each.number_saved_people);
	int number_dead_people <- 0;
	
	init {
		create building from: building_environment0_shape_file;
		create road from: road_environment0_shape_file;
		create hazard from: sea_environment0_shape_file;
		create evacuation_point from: evacuation_environment0_shape_file;
//		create evacuation_point {
//			location <- {0, 0};
//		}
		
		create inhabitant number: initial_inhabitant_number {
			safty_point <- evacuation_point closest_to self;
			location <- any_location_in(any(building));
		}
		
		road_network <- as_edge_graph(road);
	}
	
	reflex stop_sim when: empty(inhabitant) {
		do pause;
	}
}

species hazard {
	float speed <- 200 #m/#h;
	
//	geometry shape <- circle(20#m);
	
	reflex expand {
		shape <- shape + (speed * step);
	}
	
	reflex kill_inhabitant {
//		list<inhabitant> overlap_inhabitants <- inhabitant where (each overlaps self);
//		ask overlap_inhabitants {
//			do die;
//		}

		ask inhabitant overlapping self {
			number_dead_people <- number_dead_people + 1;
			do die;
		}
	}
	
	aspect default {
		draw shape color: #blue;
	}
} 

species inhabitant skills: [moving] {
	
	float perception_dist <- rnd(min_perception_distance, max_perception_distance);
	
	bool alerted <- false;
	
//	bool is_evacuated <- false update: self overlaps safty_point;
	
	geometry shape <- square(2#m);
	
	evacuation_point safty_point;
	
	
	reflex perceiving_hazard when: not alerted {
		alerted <- not empty (hazard at_distance perception_dist);
		number_perceiving_people <- number_perceiving_people + 1;
	}
	
	reflex run_away when: alerted {
//		if (location.x <= 0) {
//			location <- location - {0, 1}; 
//		} else if (location.y <= 0) {
//			location <- location - {1, 0}; 
//		} else {
//			location <- location - {1, 1};
//		}
		
		do goto target: safty_point on: road_network;
		
		if (self overlaps safty_point) {
			ask safty_point {
				do evacuate_inhabitant;
			}
			
			write "I'm safe, "+self;
			do die;
		}
	}
	
	aspect default {
		draw shape color: (alerted ? #orange : #black) border: #black;
	}
}

species evacuation_point {
	geometry shape <- circle(20#m);
	
	int number_saved_people <- 0;
	
//	int {
//		location <- any_location_in(world);
//	}

	action evacuate_inhabitant {
		number_saved_people <- number_saved_people + 1;
	}
	
	aspect default {
		draw shape color: #green border: #black;
	}
}

species building {
	aspect default {
		draw shape color: #pink;
	}
}

species road {
	aspect default {
		draw shape color: #black;
	}
}

experiment runEvacuation {
	output {
		display ui type: 2d {
			species hazard;
			species building;
			species road;
			species inhabitant;
			species evacuation_point;
		}
		
		monitor "Evacuated People" value: number_evacuated_people color: #green;
		monitor "Perceived People" value: number_perceiving_people color: #orange;
		monitor "Dead People" value: number_dead_people color:#red;
		
		display plot type: 2d {
			chart "Evacuation" type: series {
				data "Evacuated People" value: number_evacuated_people color: #green;
				data "Perceived People" value: number_perceiving_people color: #orange;
				data "Dead People" value: number_dead_people color:#red;
			}
		}
	}
}