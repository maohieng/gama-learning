/**
* Name: Flu
* Based on the internal empty template. 
* Author: MAO Hieng
* Tags: 
*/


model Flu

/* Insert your model definition here */

global {

	shape_file buildings0_shape_file <- shape_file("../includes/buildings.shp");
	shape_file roads0_shape_file <- shape_file("../includes/roads.shp");
	
	geometry shape <- envelope(buildings0_shape_file + roads0_shape_file);
	
	graph road_network;
//	map<Road, float> road_weights update: Road as_map(each::each.shape.perimeter / each.speed_rate);
	
	int HOME <- 1;
	int WORKPLACE <- 2;
	int SCHOOL <- 3;
	
	rgb DAY_COLOR <- #white;
	rgb NIGHT_COLOR <- #gray;
	
	rgb ROAD_COLOR <- #black;
	rgb HOME_COLOR <- #teal;
	rgb WORKPLACE_COLOR <- #purple;
	rgb SCHOOL_COLOR <- #orange;
	
	rgb SUSCEPTIBLE_COLOR <- #blue;
	rgb INFECTED_COLOR <- #red;
	rgb IMMUNE_COLOR <- #green;
	rgb ISOLATE_COLOR <- #yellow;
	
	geometry WORKER_SHAPE <- triangle(25);
	geometry CHILDREN_SHAPE <- square(25);
	
	int nb_schools <- 12;
	int nb_workplace <- 25;
	
	int nb_population <- 2000;
	int nb_infected <- 10;
	int nb_children <- int(nb_population * 0.3);
	
	rgb color <- DAY_COLOR;
	
	float step <- 20 #m;
	
	int getStepsByDay(int numberDay) {
		return int(numberDay*24 * 60 / step);
	}
	
	int getStepsByHour(int numberHour) {
		return int(numberHour * 60 / step);
	}
	
	int total_step_in_day <- getStepsByDay(1);
	
	int active_duration_hour <- 14; // number of hour people active
	int active_duration_step <- getStepsByHour(active_duration_hour);
	
	int tick min:1 max: total_step_in_day;
	bool is_day <- true;
	int numb_day;
	
	// Epidamic
	float infection_radius <- 5.0;
	int day_of_recovered <- 10;
	int day_of_isolation <- 12;
	int max_step_day_of_infected <- getStepsByDay(day_of_recovered);
	int max_step_day_of_isolation <- getStepsByDay(day_of_isolation);
//	float daily_recovery_rate <- 0.1; // 10%
//	float total_step_to_recover <- (100 / daily_recovery_rate) * total_step_in_day;
	
	float daily_testing_rate <- 0.01;
	float daily_vaccination_rate <- 0.0005; // 0.05%
	float mutant_variant_rate <- 0.001; // 0.1%
	float infection_rate <- 0.33; // 33%
	float vaccine_effectiveness <- 0.33; // 1/3 chance
	
	bool is_already_tested;
	
	list<Variant> variants update: reverse(Variant sort_by(each.id));
	
	init {
		
		create Building from: buildings0_shape_file {
			area <- shape.area;
//			write("Area: "+area);
		}
		
		list<Building> sortedByArea <- reverse(Building sort_by(each.area));
		
		list<Building> schools <- copy_between(sortedByArea, 0, nb_schools);
		ask schools {
			type <- SCHOOL;
		}
		
		list<Building> workplaces <- copy_between(sortedByArea, nb_schools, nb_schools+nb_workplace);
		ask workplaces {
			type <- WORKPLACE;
		}
		
		ask Building - (schools+workplaces) {
			type <- HOME;
		}
		
//		write("Sorted building: "+ sortedByArea);
		
		create Road from: roads0_shape_file;
		
		road_network <- as_edge_graph(Road);
		
		create Children number: nb_children {
			workplace <- schools closest_to(self);
		}
		
		create Worker number: (nb_population - nb_children) {
			workplace <- workplaces closest_to(self);
		}
		
		create Variant number: 1 {
	    	id <- 1;
	    	infection_probability <- infection_rate;
	    	write("First variant: infeciton_rate: "+infection_probability);
	    }
		
		ask nb_infected among (Children + Worker) {
			do infect(one_of(Variant));
		}
	    
	    create Vaccine number: 1 {
	    	effectiveness <- vaccine_effectiveness;
    	}
	}
	
	// Day and Night reflexion
	reflex tick {
		tick <- tick + 1;
		
		if (tick <= active_duration_step) {
			is_day <- true;
			color <- DAY_COLOR;
		} else {
			is_day <- false;
			color <- NIGHT_COLOR;
			is_already_tested <- false;
		}
		
		if (tick = total_step_in_day) {
			// Reset the tick
			tick <- 0;
			
			// Increase number of day
			numb_day <- numb_day + 1;
		}
	}
	
	reflex test_population when: is_day and not is_already_tested {
		int test_number <- int(nb_population * daily_testing_rate);
		
		// DO THIS DOES NOT WORK
		// list<Host> to_test_hosts <- test_number among (Children + Worker) where (each.is_recovered);
		
		// We test only people not isolated
		list<Children> to_test_children <- Children where (!each.is_isolated);
		list<Worker> to_test_woker <- Worker where (!each.is_isolated);
		list<Host> to_test_hosts <- test_number among (to_test_children + to_test_woker);
		
		// Isolate someone infected
		list<Host> to_isolated <- to_test_hosts where(each.is_infected);
		ask to_isolated {
			do isolate;
		}
		
		write("test_population: " + test_number+", isolated: "+length(to_isolated));
		
		do vaccinate_population;
		
		is_already_tested <- true;
	}
	
	action vaccinate_population {
		int numb_vaccine <- int(nb_population * daily_vaccination_rate);
		
		list<Children> invaccinated_children <- Children where (!each.is_vaccinated);
		list<Worker> invaccinated_worker <- Worker where (!each.is_vaccinated);
		
		list<Host> invaccined_hosts <- numb_vaccine among (invaccinated_children + invaccinated_worker);
		
		ask invaccined_hosts {
			do vaccinate(one_of(Vaccine));
		}
		
		write("Vaccinate population: " + numb_vaccine+", vaccinated: "+length(invaccined_hosts));
  	}
  
  reflex mutate_variants when: flip(mutant_variant_rate){
  	Variant firstMostVariant <- one_of(copy_between(variants, 0, 1));
	create Variant number: 1 {
		id <- firstMostVariant.id + 1;
   	 	infection_probability <- firstMostVariant.infection_probability * rnd(0.5, 1.5);
		write("Another variant created! infection_rate: "+infection_probability);
  	}
  }
	
}

species Variant {
  int id;
  float infection_probability;
}

species Vaccine {
  float effectiveness;
}

species Children parent: Host {
	aspect default {
		if (is_isolated) {
			draw circle(25+infection_radius) color: ISOLATE_COLOR wireframe: true;
		}
		
		if (is_immune) {
			my_color <- IMMUNE_COLOR;
		} else if (is_infected) {
			my_color <- INFECTED_COLOR;
		} else {
			my_color <- SUSCEPTIBLE_COLOR;
		}
		
		draw square(25) color: my_color;
	}
}

species Worker parent: Host {
	aspect default {
		if (is_isolated) {
			draw circle(25+infection_radius) color: ISOLATE_COLOR wireframe: true;
		}
		
		if (is_immune) {
			my_color <- IMMUNE_COLOR;
		} else if (is_infected) {
			my_color <- INFECTED_COLOR;
		} else {
			my_color <- SUSCEPTIBLE_COLOR;
		}
		
		draw triangle(25) color: my_color;
	}
}

species Host skills: [moving] {
	bool is_susceptible <- true;
	bool is_infected <- false;
  	bool is_recovered <- false;
  	bool is_vaccinated <- false;
  	bool is_immune <- false;
  	bool is_isolated <- false;
  	
  	int step_days_infected <- 0 min: 0 max: max_step_day_of_infected;
//  	int days_isolated min: 0 max: day_of_isolation;
  	int step_days_isolated <- 0 min: 0 max: max_step_day_of_isolation;
	
	Building home;
	Building workplace;
	bool went_work <- false;
	
	Building target <- nil;
	
	float speed <- 20 #km/#h;
	
	rgb my_color;
	
	float proba_leave <- 0.5 min:0.0 max:1.0;
	
	Variant variant;
	Vaccine current_vaccine;
	
	init {
		home <- one_of(Building where (each.type = HOME));
		location <- any_location_in(home);
	}
	
	action infect(Variant v) {
		variant <- v;
		is_susceptible <- false;
		is_infected <- true;
		is_recovered <- false;
		step_days_infected <- 0;
	}
	
	action isolate {
		is_isolated <- true;
		step_days_isolated <- 0;
	}
	
	action vaccinate(Vaccine v) {
		is_vaccinated <- true;
		current_vaccine <- v;
	}
	
	reflex update_health when: step_days_infected < max_step_day_of_infected {
		step_days_infected <- step_days_infected + 1;
		
      	if (step_days_infected = max_step_day_of_infected) {
//      		write("I got recovered by day! "+step_days_infected);
        	is_infected <- false;
        	is_recovered <- true;
      	}
	}
	
	reflex check_isoloation_status when: step_days_isolated < max_step_day_of_isolation {
		step_days_isolated <- step_days_isolated + 1;
		
		if (step_days_isolated = max_step_day_of_isolation) {
			// write("I'm free from isolation.");
			is_isolated <- false;
		}
	}
	
	reflex getTarget when: target = nil {
		if (is_isolated) {
			if (not (self overlaps home)) {
				write("Isolated but not home. Go back home.");
				target <- home;
			} else {
				target <- nil;
			}
			
			return;
		}
		
		if (is_day and not went_work) {
			// write("Go to work");
			target <- workplace;
			went_work <- true;
			return;
		} 
		
		if (not is_day and went_work) {
			// write("Go back home");
			target <- home;
			went_work <- false;
		}
	}
	
	reflex move when: target != nil {
		do goto target: any_location_in(target) on: road_network;// move_weights: road_weights;
	}
	
	reflex check_arrive when: (target != nil and (self overlaps target)) {
		target <- nil;
	}
	
	reflex interact when: !is_infected {
		Host infected_nearby <- one_of(at_distance(Children+Worker, infection_radius) where (each.is_infected));
		
		if (infected_nearby != nil) {
			Variant infected_variant <- infected_nearby.variant;
//			write("Found infectious one nearby! variant:"+infected_variant);
			
			float base_prob <- infected_variant.infection_probability;
			
			if (is_vaccinated) {
				base_prob <- base_prob * current_vaccine.effectiveness;
			}
			
			if (flip(base_prob)) {
//				write("I got infected.");
				do infect(infected_variant);
			}
		}
  	}
}

species Building {
	rgb color <- #pink;
	
	int type;
	float area;
	
	aspect default {
		switch (type) {
			match HOME {
				self.color <- HOME_COLOR;
			}
			match SCHOOL {
				self.color <- SCHOOL_COLOR;
			}
			match WORKPLACE {
				self.color <- WORKPLACE_COLOR;
			}
		}
		
		draw shape color: self.color;
	}
	
	aspect contaminated {
		list<Children> inhab_children <- Children select (where: each overlaps self);
		list<Worker> inhab_worker <- Worker select (where: each overlaps self);

		int nb_inhabitant <- length(inhab_children) + length(inhab_worker);
		
		int nb_infected_children <- inhab_children count(where: each.is_infected);
		int nb_infected_worker <- inhab_worker count(where: each.is_infected);

		self.color <- rgb(255- int(255/(nb_infected_children + nb_infected_worker + 1)), 0, int(255 / (nb_inhabitant + 1)));
		draw shape color: self.color;
	}
}

species Road {
	float capacity <- 1.0 + shape.perimeter / 30;
	int nb_driver <- 0 update: length(Host at_distance 1);
	float speed_rate <- 1.0 update: exp(-nb_driver / capacity) min:0.1;
	
	aspect busy {
		draw (shape buffer 1 + 50 * (1 - speed_rate)) color: ROAD_COLOR;
	}
	
	aspect default {
		draw shape color: ROAD_COLOR;
	}
}

experiment fluExp type: gui {
	parameter "Number of population" var: nb_population min: 500 max:50000 step: 100;
	parameter "Number of infection" var: nb_infected min:10 max: 200 step: 10;
	parameter "Daily testing rate" var: daily_testing_rate min: 0.0 max: 1.0 step: 0.1;
	parameter "Daily vaccination rate" var: daily_vaccination_rate min: 0.0 max: 1.0 step: 0.005;
	parameter "Number day of isolation" var: day_of_isolation min:2 max:14 step:2;
	parameter "Mutant variant rate" var: mutant_variant_rate min: 0.0 max:0.5 step:0.001;
	
	output {
		display cityView background: color {
			species Building;
			species Road;
			species Children;
			species Worker;
			
			graphics "my monitoring" { 
				int start_location <- -780;
		      	draw is_day? "Have a good Day!": "Have a good Night!" at: {start_location-80, 100} color: is_day? #black : #white font: font("Arial", 20, #bold);
		      	draw "Simulation day: "+ numb_day at: {start_location-80, 200} color: is_day? #black : #white font: font("Arial", 20); 
		      	
		      	draw circle(25) color: HOME_COLOR at:{start_location, 300};
		      	draw "Home ("+Building count(when: each.type = HOME)+")" color: HOME_COLOR at: {start_location + 50, 320} font: font("Arial", 20);
		      	
		      	draw circle(25) color: WORKPLACE_COLOR at:{start_location, 400};
		      	draw "Workplace ("+Building count(when: each.type = WORKPLACE)+")" color: WORKPLACE_COLOR at: {start_location + 50, 420} font: font("Arial", 20);
		      	
		      	draw circle(25) color: SCHOOL_COLOR at:{start_location, 500};
		      	draw "School ("+Building count(when: each.type = SCHOOL)+")" color: SCHOOL_COLOR at: {start_location + 50, 520} font: font("Arial", 20);
		      	
		      	draw triangle(30) color: SUSCEPTIBLE_COLOR at:{start_location, 600};
		      	draw "Worker ("+length(Worker)+")" color: SUSCEPTIBLE_COLOR at: {start_location + 50, 620} font: font("Arial", 20);
		      	
		      	draw square(30) color: SUSCEPTIBLE_COLOR at:{start_location, 700};
		      	draw "Children ("+length(Children)+")" color: SUSCEPTIBLE_COLOR at: {start_location + 50, 720} font: font("Arial", 20);
		   } 
		}
		
		display houseHoldInfected {
			species Building aspect: contaminated;
		}
		
		display plots type: 2d {
			chart "Epidemical" type: series {
				int nb_susceptible_children <- Children count (where: each.is_susceptible);
				int nb_susceptible_worker <- Worker count (where: each.is_susceptible);
				write("nb_susceptible_children: "+nb_susceptible_children);
				write("nb_susceptible_worker: "+nb_susceptible_worker);
				
//				int nb_infected_children <- Children count (where: each.is_infected);
//				int nb_infected_worker <- Worker count (where: each.is_infected);
//				int total_infected <- nb_infected_children+nb_infected_worker;
//				
//				int nb_recovered_children <- Children count (where: each.is_recovered);
//				int nb_recovered_worker <- Worker count (where: each.is_recovered);
				
				data "Susceptible" value: (Children + Worker) count(where: each.is_susceptible) color: SUSCEPTIBLE_COLOR;
				data "Infected" value: (Children + Worker) count(when: each.is_infected) color: INFECTED_COLOR;
		      	data "Recovered" value: (Children+Worker) count(when: each.is_recovered) color: IMMUNE_COLOR;
		      	data "Isolated" value: (Children+Worker) count(when: each.is_isolated) color: ISOLATE_COLOR;
		      	data "Vaccinated" value: (Children+Worker) count(when: each.is_vaccinated) color: #purple;
			}
		}
	}
}

//experiment batch_vaccine_analysis type: batch repeat: 5 until: cycle = 2000 {
//  parameter "daily_vaccination_rate" var:daily_vaccination_rate min: 0.1 max: 1.0 step:0.1;
//  method exhaustive;
//  
//  permanent {
//  	display d {
//  		chart "Nb Circle" type: series 
//  			x_serie_labels: daily_vaccination_rate 
//  			x_label: "daily_vaccination_rate" {
//  				data "nb circle" value: simulations mean_of(each.circle)
//  					y_err_values: [
//  						(simulations mean_of(each.circle)) - mean_deviation(simulations collect(each.circle)),
//  						(simulations mean_of(each.circle)) + mean_deviation(simulations collect(each.circle))
//  					]
//  					thinkness: 3;
//  				data "Max cycle" value: simulations max_of(each.cycle);
//				data "Min cycle" value: simulations min_of(each.cycle);
//  			}
//  	}
//  }
////
////  output {
////  	file "results.csv";
////    save "Final Infected" value: (Children + Worker) count(when: each.is_infected);
////    save "Final Recovered" value: (Children + Worker) count(where: is_recovered);
////    save "Final Vaccinated" value: (Children + Worker) count(where: is_vaccinated);
////  }
//}
