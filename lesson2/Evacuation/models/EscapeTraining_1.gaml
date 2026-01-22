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
	
	init {
		create hazard;
	}
}

species hazard {
	
	float speed <- 0.2#km/#h; 
	geometry shape <- circle(20#m);
	
	reflex expand {
		shape <- shape + (speed * step);
	}
	
	aspect default {
		draw shape color:#red;
	}
}

experiment my_experiment {
	output {
		display my_display type: 3d { 			
			species hazard;
		}
	}
}
