/***
* Name: EscapeTrainingBasic
* Author: roiarthurb
* Description: 
* Tags: Tag1, Tag2, TagN
***/

model EscapeTrainingBasic

global {
			
	geometry shape <- square(500#m);
	float step <- 10#sec;

	int nb_of_people <- 1000;
	float min_perception_distance <- 50.0;
	float max_perception_distance <- 500.0;
	
	int casualties;
	
	init {
		create hazard;
		create evacuation_point {
			location <- {0,0};
		}
		create inhabitant number:nb_of_people {
			safety_point <- any(evacuation_point);
		}
	}
	reflex stop_simu when:empty(inhabitant){
		do pause;
	}
}

species hazard {
	
	float speed <- 0.2#km/#h; 
	geometry shape <- circle(20#m);
	
	reflex expand {
		shape <- shape + (speed * step);
		
		  ask inhabitant overlapping self {
		  	casualties <- casualties + 1; 
		  	do die;
		  }
	}
	
	aspect default {
		draw shape color:#red;
	}
}

species inhabitant skills:[moving] {
	evacuation_point safety_point;
	
	float perception_dist <- rnd(min_perception_distance, max_perception_distance);
	bool alerted <- false;

	reflex perceive_hazard when: not alerted {
		alerted <- not empty (hazard at_distance perception_dist);
	}

	reflex evacuate when: alerted {
		do goto target:safety_point;
		
		if(location distance_to safety_point.location < 2#m){ 
			ask safety_point {do evacuate_inhabitant(); }
			do die;
		}
	}

	aspect default {
		draw circle(1#m) color: alerted ? #red : #blue;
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

experiment my_experiment {
	output {
		display my_display type: 3d { 			
			species hazard;
			species evacuation_point;
			species inhabitant;
		}
	}
}
