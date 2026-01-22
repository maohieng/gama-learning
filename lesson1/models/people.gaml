/**
* Name: NewModel
* Based on the internal empty template. 
* Author: maohieng
* Tags: 
*/


model People

/* Insert your model definition here */

global {
	int number_of_people <- 100 min: 10;
	
	float similarity_rate_wanted <- 0.4;
	
	float neighbours_distance <- 5.0;
	
	int total_happy_people update: people count (each.is_happy);
	
	init {
		create people number: number_of_people;
	}
	
	reflex finish_sim when: number_of_people = total_happy_people {
		write "Everyone is happy!";
		do pause;
	}
}

species people {
	
	rgb color;
	
	float similarity_rate;
	
	list<people> neighbors update: people at_distance neighbours_distance;
	
	bool is_happy update: (similarity_rate >= similarity_rate_wanted);
	
	init {
		color <- flip(0.5)? #blue : #red;
	}
	
	reflex computing_similary when: not empty(neighbors) {
		int total_neighbors <- length(neighbors);
		int same_color_neighbors <- neighbors count (each.color = self.color);
		
		similarity_rate <- same_color_neighbors / total_neighbors;
	}
	
	reflex move when: not is_happy {
		location <- any_location_in(world);
	}
	
	aspect default {
		draw triangle(1.0) color: color border: #black;
	}
}

experiment runSim {
	parameter "Total people" var: number_of_people min: 10 max: 2000 step:1;
	output {
		monitor "Happy People" value: total_happy_people;
		display displayPeople type: 2d {
			species people;
		}
	}
}