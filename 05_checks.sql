USE gaslink26;
-- These four counts should be 36, 36, 36 and 48 (or see live metadata for edge count).
SELECT count(distinct table_name) keyed_tables,count(distinct if(constraint_name='PRIMARY',table_name,NULL)) pk_tables,count(distinct if(referenced_table_name is not null,table_name,NULL)) fk_tables,count(referenced_table_name) links_n FROM information_schema.key_column_usage WHERE table_schema=database();
SELECT 'Stock conservation' test_name,count(*) violations FROM reading_log r LEFT JOIN (SELECT tank_id,day_on,sum(sent_l) sent FROM v_run GROUP BY tank_id,day_on) v USING(tank_id,day_on) JOIN tank t ON t.id=r.tank_id WHERE opening_l+coalesce(sent,0)-usage_l<>closing_l OR opening_l+coalesce(sent,0)>capacity
UNION ALL SELECT 'Continuity',count(*) FROM (SELECT opening_l,lag(closing_l) over(partition by tank_id order by day_on) prev FROM reading_log)x WHERE opening_l<>prev
UNION ALL SELECT 'Dispatch',count(*) FROM trip t JOIN truck k ON k.id=t.truck_id JOIN duty d ON d.id=t.duty_id JOIN v_run v ON v.id=t.id LEFT JOIN repair r ON r.truck_id=k.id AND r.day_on=t.day_on LEFT JOIN licence l ON l.driver_id=d.driver_id AND l.product_id=v.product_id LEFT JOIN truck_gas g ON g.truck_id=k.id AND g.product_id=v.product_id WHERE r.id IS NOT NULL OR l.id IS NULL OR g.id IS NULL OR l.valid_to<t.day_on OR d.day_on<>t.day_on OR v.sent_l>k.capacity OR k.depot_id<>v.depot_id
UNION ALL SELECT 'Plant',count(*) FROM output_log o JOIN supply s ON s.id=o.supply_id LEFT JOIN outage a ON a.depot_id=s.depot_id AND a.day_on=o.day_on LEFT JOIN (SELECT day_on,depot_id,product_id,sum(sent_l) actual FROM v_run GROUP BY day_on,depot_id,product_id)v ON v.day_on=o.day_on AND v.depot_id=s.depot_id AND v.product_id=s.product_id WHERE litres>daily_limit OR (a.id IS NOT NULL AND litres>0) OR litres<>coalesce(actual,0)
UNION ALL SELECT 'Negative balance',count(*) FROM v_balance WHERE outstanding<0
UNION ALL SELECT 'Trip grain',abs((SELECT count(*) FROM trip)-(SELECT count(*) FROM v_run))
UNION ALL SELECT 'Alert mismatch',count(*) FROM reading_log r JOIN tank t ON t.id=r.tank_id LEFT JOIN alert_event a USING(tank_id,day_on) WHERE (r.closing_l<t.reserve_l)<>(a.id IS NOT NULL)
UNION ALL SELECT 'Billing chain',count(*) FROM bill_line b JOIN invoice i ON i.id=b.invoice_id JOIN tariff a ON a.id=b.tariff_id JOIN delivery d ON d.id=b.delivery_id JOIN refill r ON r.id=d.refill_id JOIN tank t ON t.id=r.tank_id JOIN stop_log s ON s.id=d.stop_id JOIN lane l ON l.id=s.lane_id WHERE a.agreement_id<>i.agreement_id OR a.product_id<>t.product_id OR t.site_id<>l.site_id OR d.sent_l<>r.requested_l;
CREATE TEMPORARY TABLE training_copy AS SELECT id,capacity FROM tank WHERE id<4;
ALTER TABLE training_copy ADD COLUMN reviewed INT DEFAULT 0;
INSERT INTO training_copy VALUES(99,500,0);
UPDATE training_copy SET reviewed=1 WHERE id=99;
DELETE FROM training_copy WHERE id=99;
TRUNCATE TABLE training_copy;
DROP TEMPORARY TABLE training_copy;
START TRANSACTION;
INSERT INTO reading_log VALUES(900001,1,'2026-11-28',2500,600,1900);
SELECT * FROM alert_event WHERE id=-900001;
ROLLBACK;
SELECT count(*) residual_demo_rows FROM alert_event WHERE id=-900001;
