CREATE DATABASE gaslink26;
USE gaslink26;
CREATE TABLE region (
  id INT PRIMARY KEY,
  parent_id INT NULL,
  FOREIGN KEY (parent_id) REFERENCES region(id),
  label VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE depot (
  id INT PRIMARY KEY,
  region_id INT NOT NULL,
  FOREIGN KEY (region_id) REFERENCES region(id),
  label VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE buyer (
  id INT PRIMARY KEY,
  region_id INT NOT NULL,
  FOREIGN KEY (region_id) REFERENCES region(id),
  segment VARCHAR(60) NOT NULL,
  label VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE site (
  id INT PRIMARY KEY,
  buyer_id INT NOT NULL,
  FOREIGN KEY (buyer_id) REFERENCES buyer(id),
  address_label VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE agreement (
  id INT PRIMARY KEY,
  buyer_id INT NOT NULL,
  FOREIGN KEY (buyer_id) REFERENCES buyer(id),
  due_days INT NOT NULL CHECK (due_days > 0)
) ENGINE=InnoDB;
CREATE TABLE lane (
  id INT PRIMARY KEY,
  depot_id INT NOT NULL,
  FOREIGN KEY (depot_id) REFERENCES depot(id),
  site_id INT NOT NULL,
  FOREIGN KEY (site_id) REFERENCES site(id),
  km INT NOT NULL CHECK (km > 0),
  UNIQUE (depot_id,site_id)
) ENGINE=InnoDB;
CREATE TABLE product (
  id INT PRIMARY KEY,
  region_id INT NOT NULL,
  FOREIGN KEY (region_id) REFERENCES region(id),
  gas_code VARCHAR(60) NOT NULL,
  UNIQUE (region_id,gas_code)
) ENGINE=InnoDB;
CREATE TABLE tariff (
  id INT PRIMARY KEY,
  agreement_id INT NOT NULL,
  FOREIGN KEY (agreement_id) REFERENCES agreement(id),
  product_id INT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES product(id),
  price DECIMAL(13,2) NOT NULL CHECK (price > 0),
  UNIQUE (agreement_id,product_id)
) ENGINE=InnoDB;
CREATE TABLE supply (
  id INT PRIMARY KEY,
  depot_id INT NOT NULL,
  FOREIGN KEY (depot_id) REFERENCES depot(id),
  product_id INT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES product(id),
  cost DECIMAL(13,2) NOT NULL CHECK (cost > 0),
  daily_limit INT NOT NULL CHECK (daily_limit > 0),
  UNIQUE (depot_id,product_id)
) ENGINE=InnoDB;
CREATE TABLE output_log (
  id INT PRIMARY KEY,
  supply_id INT NOT NULL,
  FOREIGN KEY (supply_id) REFERENCES supply(id),
  day_on DATE NOT NULL,
  litres INT NOT NULL CHECK (litres >= 0),
  UNIQUE (supply_id,day_on)
) ENGINE=InnoDB;
CREATE TABLE tank (
  id INT PRIMARY KEY,
  site_id INT NOT NULL,
  FOREIGN KEY (site_id) REFERENCES site(id),
  product_id INT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES product(id),
  capacity INT NOT NULL CHECK (capacity > 0),
  reserve_l INT NOT NULL CHECK (reserve_l > 0),
  CHECK (reserve_l < capacity)
) ENGINE=InnoDB;
CREATE TABLE forecast (
  id INT PRIMARY KEY,
  tank_id INT NOT NULL,
  FOREIGN KEY (tank_id) REFERENCES tank(id),
  day_on DATE NOT NULL,
  planned_l INT NOT NULL CHECK (planned_l > 0),
  UNIQUE (tank_id,day_on)
) ENGINE=InnoDB;
CREATE TABLE reading_log (
  id INT PRIMARY KEY,
  tank_id INT NOT NULL,
  FOREIGN KEY (tank_id) REFERENCES tank(id),
  day_on DATE NOT NULL,
  opening_l INT NOT NULL CHECK (opening_l >= 0),
  usage_l INT NOT NULL CHECK (usage_l > 0),
  closing_l INT NOT NULL CHECK (closing_l >= 0),
  UNIQUE (tank_id,day_on)
) ENGINE=InnoDB;
CREATE TABLE refill (
  id INT PRIMARY KEY,
  tank_id INT NOT NULL,
  FOREIGN KEY (tank_id) REFERENCES tank(id),
  needed DATE NOT NULL,
  requested_l INT NOT NULL CHECK (requested_l > 0),
  UNIQUE (tank_id,needed)
) ENGINE=InnoDB;
CREATE TABLE alert_event (
  id INT PRIMARY KEY,
  tank_id INT NOT NULL,
  FOREIGN KEY (tank_id) REFERENCES tank(id),
  day_on DATE NOT NULL,
  gap_l INT NOT NULL CHECK (gap_l >= 0),
  UNIQUE (tank_id,day_on)
) ENGINE=InnoDB;
CREATE TABLE outage (
  id INT PRIMARY KEY,
  depot_id INT NOT NULL,
  FOREIGN KEY (depot_id) REFERENCES depot(id),
  day_on DATE NOT NULL,
  hours_down INT NOT NULL CHECK (hours_down > 0),
  CHECK (hours_down <= 24)
) ENGINE=InnoDB;
CREATE TABLE backup_lane (
  id INT PRIMARY KEY,
  tank_id INT NOT NULL,
  FOREIGN KEY (tank_id) REFERENCES tank(id),
  lane_id INT NOT NULL,
  FOREIGN KEY (lane_id) REFERENCES lane(id),
  UNIQUE (tank_id,lane_id)
) ENGINE=InnoDB;
CREATE TABLE audit_event (
  id INT PRIMARY KEY,
  refill_id INT NOT NULL,
  FOREIGN KEY (refill_id) REFERENCES refill(id),
  event_name VARCHAR(60) NOT NULL,
  day_on DATE NOT NULL
) ENGINE=InnoDB;
CREATE TABLE truck (
  id INT PRIMARY KEY,
  depot_id INT NOT NULL,
  FOREIGN KEY (depot_id) REFERENCES depot(id),
  capacity INT NOT NULL CHECK (capacity > 0),
  plate VARCHAR(60) NOT NULL,
  UNIQUE (plate)
) ENGINE=InnoDB;
CREATE TABLE truck_gas (
  id INT PRIMARY KEY,
  truck_id INT NOT NULL,
  FOREIGN KEY (truck_id) REFERENCES truck(id),
  product_id INT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES product(id),
  UNIQUE (truck_id,product_id)
) ENGINE=InnoDB;
CREATE TABLE repair (
  id INT PRIMARY KEY,
  truck_id INT NOT NULL,
  FOREIGN KEY (truck_id) REFERENCES truck(id),
  day_on DATE NOT NULL,
  reason VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE driver (
  id INT PRIMARY KEY,
  depot_id INT NOT NULL,
  FOREIGN KEY (depot_id) REFERENCES depot(id),
  label VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE licence (
  id INT PRIMARY KEY,
  driver_id INT NOT NULL,
  FOREIGN KEY (driver_id) REFERENCES driver(id),
  product_id INT NOT NULL,
  FOREIGN KEY (product_id) REFERENCES product(id),
  valid_to DATE NOT NULL,
  UNIQUE (driver_id,product_id)
) ENGINE=InnoDB;
CREATE TABLE duty (
  id INT PRIMARY KEY,
  driver_id INT NOT NULL,
  FOREIGN KEY (driver_id) REFERENCES driver(id),
  day_on DATE NOT NULL,
  available_h INT NOT NULL CHECK (available_h > 0),
  UNIQUE (driver_id,day_on),
  CHECK (available_h <= 24)
) ENGINE=InnoDB;
CREATE TABLE trip (
  id INT PRIMARY KEY,
  truck_id INT NOT NULL,
  FOREIGN KEY (truck_id) REFERENCES truck(id),
  duty_id INT NOT NULL,
  FOREIGN KEY (duty_id) REFERENCES duty(id),
  day_on DATE NOT NULL,
  UNIQUE (truck_id,day_on),
  UNIQUE (duty_id)
) ENGINE=InnoDB;
CREATE TABLE stop_log (
  id INT PRIMARY KEY,
  trip_id INT NOT NULL,
  FOREIGN KEY (trip_id) REFERENCES trip(id),
  lane_id INT NOT NULL,
  FOREIGN KEY (lane_id) REFERENCES lane(id),
  seq INT NOT NULL CHECK (seq > 0),
  UNIQUE (trip_id,seq)
) ENGINE=InnoDB;
CREATE TABLE delivery (
  id INT PRIMARY KEY,
  stop_id INT NOT NULL,
  FOREIGN KEY (stop_id) REFERENCES stop_log(id),
  refill_id INT NOT NULL,
  FOREIGN KEY (refill_id) REFERENCES refill(id),
  sent_l INT NOT NULL CHECK (sent_l > 0),
  CHECK (sent_l > 0)
) ENGINE=InnoDB;
CREATE TABLE expense (
  id INT PRIMARY KEY,
  trip_id INT NOT NULL,
  FOREIGN KEY (trip_id) REFERENCES trip(id),
  kind VARCHAR(60) NOT NULL,
  amount DECIMAL(13,2) NOT NULL CHECK (amount > 0),
  UNIQUE (trip_id,kind)
) ENGINE=InnoDB;
CREATE TABLE incident (
  id INT PRIMARY KEY,
  trip_id INT NOT NULL,
  FOREIGN KEY (trip_id) REFERENCES trip(id),
  delay_h INT NOT NULL CHECK (delay_h > 0),
  reason VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE inspection (
  id INT PRIMARY KEY,
  delivery_id INT NOT NULL,
  FOREIGN KEY (delivery_id) REFERENCES delivery(id),
  result_code VARCHAR(60) NOT NULL,
  UNIQUE (delivery_id)
) ENGINE=InnoDB;
CREATE TABLE invoice (
  id INT PRIMARY KEY,
  agreement_id INT NOT NULL,
  FOREIGN KEY (agreement_id) REFERENCES agreement(id),
  issued DATE NOT NULL
) ENGINE=InnoDB;
CREATE TABLE bill_line (
  id INT PRIMARY KEY,
  invoice_id INT NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES invoice(id),
  delivery_id INT NOT NULL,
  FOREIGN KEY (delivery_id) REFERENCES delivery(id),
  tariff_id INT NOT NULL,
  FOREIGN KEY (tariff_id) REFERENCES tariff(id),
  UNIQUE (delivery_id)
) ENGINE=InnoDB;
CREATE TABLE receipt (
  id INT PRIMARY KEY,
  invoice_id INT NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES invoice(id),
  paid DATE NOT NULL,
  amount DECIMAL(13,2) NOT NULL CHECK (amount > 0)
) ENGINE=InnoDB;
CREATE TABLE credit_note (
  id INT PRIMARY KEY,
  invoice_id INT NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES invoice(id),
  amount DECIMAL(13,2) NOT NULL CHECK (amount > 0),
  reason VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE collection_call (
  id INT PRIMARY KEY,
  invoice_id INT NOT NULL,
  FOREIGN KEY (invoice_id) REFERENCES invoice(id),
  day_on DATE NOT NULL,
  outcome VARCHAR(60) NOT NULL
) ENGINE=InnoDB;
CREATE TABLE survey (
  id INT PRIMARY KEY,
  delivery_id INT NOT NULL,
  FOREIGN KEY (delivery_id) REFERENCES delivery(id),
  stars INT NOT NULL CHECK (stars > 0),
  UNIQUE (delivery_id),
  CHECK (stars <= 5)
) ENGINE=InnoDB;
ALTER TABLE reading_log ADD INDEX ix_day (day_on,tank_id);
ALTER TABLE trip ADD INDEX ix_tripday(day_on);
