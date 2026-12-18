USE gaslink26;
CREATE VIEW v_balance AS
SELECT i.id,i.agreement_id,i.issued,DATE_ADD(i.issued,INTERVAL a.due_days DAY) due_on,
 b.gross,coalesce(c.credit,0) credit,coalesce(p.cash,0) cash,
 b.gross-coalesce(c.credit,0)-coalesce(p.cash,0) outstanding
FROM invoice i JOIN agreement a ON a.id=i.agreement_id
JOIN (SELECT invoice_id,sum(sent_l*price) gross FROM bill_line b JOIN delivery d ON d.id=b.delivery_id JOIN tariff t ON t.id=b.tariff_id GROUP BY invoice_id)b ON b.invoice_id=i.id
LEFT JOIN (SELECT invoice_id,sum(amount) cash FROM receipt GROUP BY invoice_id)p ON p.invoice_id=i.id
LEFT JOIN (SELECT invoice_id,sum(amount) credit FROM credit_note GROUP BY invoice_id)c ON c.invoice_id=i.id;
CREATE VIEW v_run AS
SELECT r.id,r.day_on,l.depot_id,l.km,l.site_id,x.id tank_id,x.product_id,y.id buyer_id,y.segment,
 d.sent_l,t.capacity,i.gross,i.credit,e.fuel,e.total,d.sent_l*u.cost production,
 i.gross-i.credit-e.total-d.sent_l*u.cost contribution
FROM trip r JOIN truck t ON t.id=r.truck_id JOIN stop_log s ON s.trip_id=r.id
JOIN lane l ON l.id=s.lane_id JOIN delivery d ON d.stop_id=s.id
JOIN refill q ON q.id=d.refill_id JOIN tank x ON x.id=q.tank_id
JOIN site z ON z.id=x.site_id JOIN buyer y ON y.id=z.buyer_id
JOIN supply u ON u.depot_id=l.depot_id AND u.product_id=x.product_id
JOIN bill_line b ON b.delivery_id=d.id JOIN v_balance i ON i.id=b.invoice_id
JOIN (SELECT trip_id,sum(amount) total,sum(if(kind='Fuel',amount,0)) fuel FROM expense GROUP BY trip_id)e ON e.trip_id=r.id;
CREATE VIEW v_risk AS
SELECT r.tank_id,r.day_on,r.closing_l,t.reserve_l,f.planned_l,
 ROUND(24*(r.closing_l-t.reserve_l)/f.planned_l,2) hours_to_reserve
FROM reading_log r JOIN tank t ON t.id=r.tank_id JOIN forecast f ON f.tank_id=t.id AND f.day_on=r.day_on;
DELIMITER $$
CREATE TRIGGER guard_read BEFORE INSERT ON reading_log FOR EACH ROW
BEGIN
 IF greatest(NEW.opening_l,NEW.closing_l)>(SELECT capacity FROM tank WHERE id=NEW.tank_id)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tank capacity exceeded'; END IF;
END$$
CREATE TRIGGER log_shortfall AFTER INSERT ON reading_log FOR EACH ROW
BEGIN
 DECLARE floor_l INT;
 SELECT reserve_l INTO floor_l FROM tank WHERE id=NEW.tank_id;
 IF NEW.closing_l<floor_l THEN INSERT INTO alert_event VALUES(-NEW.id,NEW.tank_id,NEW.day_on,floor_l-NEW.closing_l); END IF;
END$$
CREATE PROCEDURE risk_list(IN horizon_h INT)
BEGIN
 SELECT * FROM v_risk WHERE day_on=(SELECT max(day_on) FROM reading_log) AND hours_to_reserve<=horizon_h ORDER BY hours_to_reserve;
END$$
CREATE PROCEDURE fuel_test(IN pct DECIMAL(6,2))
BEGIN
 SELECT depot_id,sum(contribution) baseline,round(sum(contribution-fuel*pct/100),2) revised FROM v_run GROUP BY depot_id;
END$$
CREATE PROCEDURE closure_test(IN hub INT, IN start_day DATE, IN days_off INT)
BEGIN
 SELECT v.depot_id,b.depot_id alternative,count(*) trips,sum(v.sent_l) litres,sum((b.km-v.km)*44) added_fuel
 FROM v_run v JOIN backup_lane k ON k.tank_id=v.tank_id JOIN lane b ON b.id=k.lane_id
 WHERE v.depot_id=hub AND b.depot_id<>hub AND v.day_on>=start_day AND v.day_on<DATE_ADD(start_day,INTERVAL days_off DAY)
 GROUP BY v.depot_id,b.depot_id;
END$$
DELIMITER ;
