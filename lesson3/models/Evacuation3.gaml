/**
* Name: Evacuation3
* Based on the internal empty template. 
* Author: maohieng
* Tags: 
*/


model Evacuation3

/* Insert your model definition here */

global {
	
//	float step <- 10#sec;c
	
	shape_file sea_environment0_shape_file <- shape_file("../includes/sea_environment.shp");

	shape_file road_environment0_shape_file <- shape_file("../includes/road_environment.shp");

	shape_file building_environment0_shape_file <- shape_file("../includes/building_environment.shp");

	shape_file evacuation_environment0_shape_file <- shape_file("../includes/evacuation_environment.shp");

	
	geometry shape <- envelope(
		sea_environment0_shape_file,
		road_environment0_shape_file,
		building_environment0_shape_file,
		evacuation_environment0_shape_file
	);
	
	graph road_network;
	
//	Constants
	int init_number_inhabitant <- 500;
	
	float time_before_hazard <- 15#mn;
	
	int nb_stages <- 8;
	
	string the_alert_strategy <- "DEFAULT" among:["STAGED","SPATIAL","DEFAULT"];
	
//	float default_inhabitant_speed <- 10 #km/#h;
	
//	float min_danger_perception_distant <- 50.0;
//	float max_danger_perception_distant <- 500.0;
	
//	Variables
	int number_perceiving_people <- 0;
	int number_killed_people <- 0;
	
	int number_evacuated_people update: sum(evacuation_point accumulate each.numb_evacuated_people);
	
	map<road,float> road_weights;
	
	init {
		create building from: building_environment0_shape_file;
		create road from: road_environment0_shape_file;
		create hazard from: sea_environment0_shape_file;
		create evacuation_point from: evacuation_environment0_shape_file;
		create inhabitant number:init_number_inhabitant {
			safty_point <- evacuation_point closest_to self;
			location <- any_location_in(any(building));
//			danger_perception_distant <- rnd(min_danger_perception_distant, max_danger_perception_distant);
		}
		
		road_weights <- road as_map (each::each.shape.perimeter);
		road_network <- as_edge_graph(road) with_weights road_weights;
		
		create crisis_manager;
	}
	
	
	//Reflex to update the speed of the roads according to the weights
	reflex update_road_speed {
//		road_weights <- road as_map (each::(each.shape.perimeter / each.speed_coeff * (each.blocked ? 100000.0 : 1.0)));
		road_network <- road_network with_weights road_weights;
	}
	
	reflex stop_sim when: empty(inhabitant) {
		do pause;
	}
}

species evacuation_point {
	int numb_evacuated_people;
	
	action evacuate_people {
		numb_evacuated_people <- numb_evacuated_people + 1; 
	}
	
	aspect default {
		draw circle(20#m) color: # green;
	}
}

species inhabitant skills: [moving] {
	
//	float speed <- default_inhabitant_speed;
	
//	float danger_perception_distant;
	
	bool alerted <- false;
	
	evacuation_point safty_point;
	
//	reflex scan_danger when: not alerted {
//		alerted <- not empty (hazard at_distance danger_perception_distant);
//		if (alerted) {
//			number_perceiving_people <- number_perceiving_people +1;
//		}
//	}
	
	reflex run_away when: alerted {
		do goto target: safty_point on: road_network;
		
		if (current_edge != nil) {
			road current_road <- road(current_edge);
			current_road.numb_user <- current_road.numb_user + 1; 
		}
	}
	
	reflex arrive_evacuate_point when: self overlaps safty_point {
		ask safty_point {
			do evacuate_people;
		}
		
//		write ""+self+": I'm safe.";
		
		do die;
	}
	
	aspect default {
		draw square(4#m) color: alerted ? #red : #black;
	}
}

species hazard {
	
	float expand_speed <- 400 #m/#h;

	date catastrophe_date;
	
	init {
		catastrophe_date <- current_date + time_before_hazard;
	}
	
	
	reflex expand when: catastrophe_date < current_date {
		shape <- shape + (expand_speed * step);
	}
	
	reflex swallow_people {
		ask inhabitant overlapping self {
			number_killed_people <- number_killed_people + 1;
			do die;
		}
	}
	
	aspect default {
		draw shape color: #blue;
	}
}

species building {
	aspect default {
		draw shape color: # pink;
	}
}

species road {
	
//	bool blocked <- false;
	int numb_user;
	int capacity <- int(shape.perimeter * 8);
	
	float speed_coeff;
	
	reflex update_weights {
		// We simulate congestion using Underwood function. The more user, the closer to 0		
		speed_coeff <- exp(-numb_user/capacity);
		
		road_weights[self] <- (shape.perimeter / speed_coeff);
		
		numb_user <- 0;
	}
	
	aspect default {
		draw shape width:4#m-(3*speed_coeff)#m color: rgb(int(55+200*numb_user/shape.perimeter), 0, 0);
//		draw (shape +5) color:blocked ? #red: #white;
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
		} else {	
			if(cycle = 0){
				return true;
			} else {
				return false;
			}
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
		list<inhabitant> targets <- alert_target();
		ask targets {
			if (not self.alerted) {
				number_perceiving_people <- number_perceiving_people + 1;
			} 
			
			self.alerted <- true;
		}
	} 
	
}

experiment base {
	parameter "Alert Strategy" var:the_alert_strategy init:"DEFAULT" among:["STAGED","SPATIAL","DEFAULT"];
	
	output {
		monitor "Number of Evacuated" value: number_evacuated_people color: #green;
		monitor "Number of Perceived" value: number_perceiving_people color: #yellow;
		monitor "Number of Killed" value: number_killed_people color: #red;
	}
}

experiment exp parent: base {
	output {
		display ui type: 2d {
			species building;
			species road refresh:true;
			species hazard;
			species inhabitant; 
			species evacuation_point;
		}
	}
}

experiment plots parent: base {
	
	output {
		display plot type: 2d {
			chart "Inhabitants" type: series { 
				data "Number of Evacuated" value: number_evacuated_people color: #green;
				data "Number of Perceived" value: number_perceiving_people color: #yellow;
				data "Number of Killed" value: number_killed_people color: #red;
			}
		}
	}
}