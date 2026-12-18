USE gaslink26;
-- Q01  Network contribution
SELECT sum(gross) gross,sum(credit) credits,sum(production) gas_cost,sum(total) logistics,sum(contribution) margin FROM v_run;

-- Q02  Hub performance
SELECT depot_id,count(*) trips,sum(contribution) margin,round(sum(contribution)/sum(sent_l),3) per_l FROM v_run GROUP BY depot_id ORDER BY margin DESC;

-- Q03  Customer segments
SELECT segment,count(*) trips,sum(sent_l) litres,sum(contribution) margin FROM v_run GROUP BY segment;

-- Q04  Loss exposure
SELECT count(*) trips,sum(contribution<0) loss_trips,sum(least(0,contribution)) losses FROM v_run;

-- Q05  Loss accounts
SELECT buyer_id,sum(contribution) margin FROM v_run GROUP BY buyer_id HAVING margin<0 ORDER BY margin;

-- Q06  Price sensitivity
SELECT sum(fuel) fuel,sum(contribution) base,sum(contribution-fuel*.2) stressed FROM v_run;

-- Q07  Distance economics
SELECT if(km>110,'Long','Short') band,count(*) n,round(avg(credit>0)*100,2) delay_pct,round(avg(contribution),2) margin FROM v_run GROUP BY band;

-- Q08  Products
SELECT product_id,sum(sent_l) litres,sum(contribution) margin FROM v_run GROUP BY product_id;

-- Q09  Reserve breaches
SELECT count(*) tank_days,count(distinct tank_id) tanks,max(gap_l) worst_gap FROM alert_event;

-- Q10  Forecast error
SELECT round(avg(abs(usage_l-planned_l)/nullif(usage_l,0))*100,2) mape,round(avg(usage_l-planned_l),2) bias_l FROM reading_log r JOIN forecast f USING(tank_id,day_on);

-- Q11  Urgent tanks
SELECT sum(hours_to_reserve<=0) breached,sum(hours_to_reserve<=24) within_day,sum(hours_to_reserve<=48) within_two FROM v_risk WHERE day_on=(SELECT max(day_on) FROM reading_log);

-- Q12  Demand variation
SELECT tank_id,round(stddev_pop(usage_l)/avg(usage_l),4) cv FROM reading_log GROUP BY tank_id ORDER BY cv DESC;

-- Q13  Credit risk
SELECT sum(outstanding) open_inr,sum(if(due_on<'2026-11-27',outstanding,0)) overdue FROM v_balance;

-- Q14  Ageing
SELECT case when due_on>='2026-11-27' then 'Current' when datediff('2026-11-27',due_on)<=15 then '1-15' else '16+' end bucket,count(*) bills,sum(outstanding) balance FROM v_balance WHERE outstanding>0 GROUP BY bucket;

-- Q15  Fleet fill
SELECT depot_id,round(100*sum(sent_l)/sum(capacity),2) fill_pct FROM v_run GROUP BY depot_id;

-- Q16  Production peak
SELECT s.depot_id,s.product_id,round(100*max(o.litres/s.daily_limit),2) peak_pct FROM output_log o JOIN supply s ON s.id=o.supply_id GROUP BY s.depot_id,s.product_id ORDER BY peak_pct DESC;

-- Q17  Backup use
SELECT count(*) diversions,sum(v.sent_l) litres,sum((v.km-p.km)*44) incremental_fuel FROM v_run v JOIN lane p ON p.site_id=v.site_id AND p.km<=145 WHERE v.km>145;

-- Q18  Driver workload
SELECT driver_id,count(*) trips FROM trip t JOIN duty d ON d.id=t.duty_id GROUP BY driver_id ORDER BY trips DESC;

-- Q19  Service burden
SELECT truck_id,count(*) service_days FROM repair GROUP BY truck_id ORDER BY service_days DESC;

-- Q20  Delay impact
SELECT if(credit>0,'Late','On time') status_group,round(avg(stars),2) score,count(*) responses FROM v_run v JOIN stop_log s ON s.trip_id=v.id JOIN delivery d ON d.stop_id=s.id JOIN survey y ON y.delivery_id=d.id GROUP BY status_group;

-- Q21  Reminder recovery
SELECT outcome,count(*) calls,sum(outstanding=0) settled FROM collection_call c JOIN v_balance b ON b.id=c.invoice_id GROUP BY outcome;

-- Q22  Trip trend
SELECT month(day_on) m,count(*) runs,count(*)-lag(count(*)) over(order by month(day_on)) change_n FROM v_run GROUP BY month(day_on);

-- Q23  Top accounts per hub
SELECT * FROM (SELECT depot_id,buyer_id,sum(contribution) margin,dense_rank() over(partition by depot_id order by sum(contribution) desc) pos FROM v_run GROUP BY depot_id,buyer_id) z WHERE pos<=3;

-- Q24  Rolling loads
SELECT day_on,sum(sent_l) litres,round(avg(sum(sent_l)) over(order by day_on rows 6 preceding),1) rolling_l FROM v_run GROUP BY day_on ORDER BY day_on;

-- Q25  Refill intervals
SELECT tank_id,needed,datediff(needed,lag(needed) over(partition by tank_id order by needed)) gap_days FROM refill ORDER BY tank_id,needed;

-- Q26  Idle fleet
SELECT id FROM truck t WHERE NOT EXISTS (SELECT 1 FROM trip r WHERE r.truck_id=t.id);

-- Q27  Plant closure
CALL closure_test(3,'2026-07-01',7);

-- Q28  Fuel shock
CALL fuel_test(20);

-- Q29  Next dispatch
CALL risk_list(24);

-- Q30  Threshold replay
SELECT sum(closing_l<2000) breaches,sum(opening_l-planned_l<=2500 AND opening_l-planned_l>2100) extra_reviews,sum(closing_l<2000 AND opening_l-planned_l<=2500 AND opening_l-planned_l>2100) flagged FROM reading_log JOIN forecast USING(tank_id,day_on);

-- Q31  Regional hierarchy
WITH RECURSIVE geo AS (SELECT id,label,0 lvl FROM region WHERE parent_id IS NULL UNION ALL SELECT r.id,r.label,g.lvl+1 FROM region r JOIN geo g ON r.parent_id=g.id) SELECT * FROM geo;

-- Q32  Unserved demand
SELECT count(*) missing FROM refill q LEFT JOIN delivery d ON d.refill_id=q.id WHERE d.id IS NULL;
