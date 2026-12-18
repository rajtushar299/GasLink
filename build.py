from pathlib import Path
import random,csv,datetime as dt,json
R=random.Random(48)
P=Path('GasLink');P.mkdir(exist_ok=True)
spec="""region parent_id:region? label:s
depot region_id:region label:s
buyer region_id:region segment:s label:s
site buyer_id:buyer address_label:s
agreement buyer_id:buyer due_days:i
lane depot_id:depot site_id:site km:i
product region_id:region gas_code:s
tariff agreement_id:agreement product_id:product price:m
supply depot_id:depot product_id:product cost:m daily_limit:i
output_log supply_id:supply day_on:d litres:n
tank site_id:site product_id:product capacity:i reserve_l:i
forecast tank_id:tank day_on:d planned_l:i
reading_log tank_id:tank day_on:d opening_l:n usage_l:i closing_l:n
refill tank_id:tank needed:d requested_l:i
alert_event tank_id:tank day_on:d gap_l:n
outage depot_id:depot day_on:d hours_down:i
backup_lane tank_id:tank lane_id:lane
audit_event refill_id:refill event_name:s day_on:d
truck depot_id:depot capacity:i plate:s
truck_gas truck_id:truck product_id:product
repair truck_id:truck day_on:d reason:s
driver depot_id:depot label:s
licence driver_id:driver product_id:product valid_to:d
duty driver_id:driver day_on:d available_h:i
trip truck_id:truck duty_id:duty day_on:d
stop_log trip_id:trip lane_id:lane seq:i
delivery stop_id:stop_log refill_id:refill sent_l:i
expense trip_id:trip kind:s amount:m
incident trip_id:trip delay_h:i reason:s
inspection delivery_id:delivery result_code:s
invoice agreement_id:agreement issued:d
bill_line invoice_id:invoice delivery_id:delivery tariff_id:tariff
receipt invoice_id:invoice paid:d amount:m
credit_note invoice_id:invoice amount:m reason:s
collection_call invoice_id:invoice day_on:d outcome:s
survey delivery_id:delivery stars:i"""
S={l.split()[0]:dict(x.split(':') for x in l.split()[1:]) for l in spec.splitlines()}
types=dict(s='VARCHAR(60)',m='DECIMAL(13,2)',i='INT',n='INT',d='DATE')
U=dict(lane='depot_id site_id',tariff='agreement_id product_id',supply='depot_id product_id',output_log='supply_id day_on',forecast='tank_id day_on',reading_log='tank_id day_on',truck_gas='truck_id product_id',licence='driver_id product_id',duty='driver_id day_on',trip='truck_id day_on',stop_log='trip_id seq',bill_line='delivery_id',inspection='delivery_id',survey='delivery_id',truck='plate',refill='tank_id needed',backup_lane='tank_id lane_id',alert_event='tank_id day_on',product='region_id gas_code',expense='trip_id kind')
checks=dict(tank='reserve_l < capacity',survey='stars <= 5',duty='available_h <= 24',outage='hours_down <= 24',delivery='sent_l > 0')
db='gaslink26'
ddl='CREATE DATABASE '+db+';\nUSE '+db+';\n'
use='USE '+db+';\n'
D={t:[] for t in S}
edges=[]
for t,f in S.items():
 a=['id INT PRIMARY KEY']
 for c,k in f.items():
  a.append(c+' '+types.get(k,'INT')+(' NULL' if '?' in k else ' NOT NULL')+(f' CHECK ({c} '+('>= 0' if k=='n' else '> 0')+')' if k in ('m','i','n') else ''))
  if k.strip('?') in S:
   b=k.strip('?');edges.append([t,c,b]);a.append(f'FOREIGN KEY ({c}) REFERENCES {b}(id)')
 if t in U:a.append('UNIQUE ('+U[t].replace(' ',',')+')')
 if t in checks:a.append('CHECK ('+checks[t]+')')
 if t=='trip':a.append('UNIQUE (duty_id)')
 ddl+='CREATE TABLE '+t+' (\n  '+',\n  '.join(a)+'\n) ENGINE=InnoDB;\n'
ddl+='ALTER TABLE reading_log ADD INDEX ix_day (day_on,tank_id);\nALTER TABLE trip ADD INDEX ix_tripday(day_on);\n'
(P/'01_schema.sql').write_text(ddl)
def add(t,*v):
 i=len(D[t])+1;assert len(v)==len(S[t]),t;D[t].append((i,*v));return i
def day(i):return str(dt.date(2026,6,1)+dt.timedelta(i))
add('region',None,'India')
for j,name in enumerate(['Delhi','Haryana','Jharkhand','West Bengal','Uttar Pradesh']):
 add('region',1,name);add('depot',j+2,name+' Hub')
for g,name in enumerate(['O2','N2','Ar'],1):add('product',1,name)
for h in range(1,6):
 for g in range(1,4):add('supply',h,g,3+g,160000)
for i in range(1,401):
 h=(i-1)%5+1;g=1 if i%4==0 else 1+i%3
 add('buyer',h+1,'Hospital' if i%4==0 else 'Factory',f'Account {i:03}')
 add('site',i,'Site '+str(i));add('agreement',i,R.choice([15,30,45]))
 add('tariff',i,g,3+g+R.choice([1,2,3,4]));add('tank',i,g,12000,2000)
 add('lane',h,i,R.randint(12,145));l=add('lane',h%5+1,i,R.randint(155,250));add('backup_lane',i,l)
for j in range(1,151):
 h=(j-1)%5+1;add('truck',h,12000,'GL'+str(j));add('driver',h,'D'+str(j))
 for g in range(1,4):add('truck_gas',j,g);add('licence',j,g,'2027-03-31')
left={i:R.randint(5000,11500) for i in range(1,401)}
for d in range(180):
 date=day(d);loads={};used=set()
 if d in (35,90,140):add('outage',3,date,24)
 for j in range(1,151):
  add('duty',j,date,10)
  if R.random()<.04:add('repair',j,date,'Service');used.add(j)
 for i,b in sorted(left.items(),key=lambda x:x[1]):
  g=D['tank'][i-1][2];h=(i-1)%5+1
  plan=650+i%11*85
  u=min(b,round(plan*R.uniform(.68,1.38)))
  add('forecast',i,date,plan);sent=0
  if b-plan<=2100:
   req=add('refill',i,date,12000-b);add('audit_event',req,'Opened',date)
   for hub,lane in [(h,2*i-1),(h%5+1,2*i)]:
    if hub==3 and d in (35,90,140):continue
    j=next((j for j in range(hub,151,5) if j not in used),None)
    if not j:continue
    used.add(j);sent=12000-b
    loads[hub,g]=loads.get((hub,g),0)+sent
    tr=add('trip',j,d*150+j,date);s=add('stop_log',tr,lane,1);v=add('delivery',s,req,sent)
    km=D['lane'][lane-1][3]
    add('expense',tr,'Fuel',km*44);add('expense',tr,'Crew',1700)
    late=R.random()<(0.18 if km>110 else .05)
    if late:add('incident',tr,R.randint(1,5),'Traffic')
    add('inspection',v,'Accepted');add('audit_event',req,'Closed',date)
    inv=add('invoice',i,date);add('bill_line',inv,v,i)
    if late:add('credit_note',inv,900,'Delay')
    lag=R.randint(5,56);due=D['agreement'][i-1][2]
    if d+lag<180:add('receipt',inv,day(d+lag),sent*D['tariff'][i-1][3]-900*late)
    if lag>due and d+due+1<180:add('collection_call',inv,day(d+due+1),'Reminder')
    if R.random()<.55:add('survey',v,R.choice([2,3] if late else [4,5]))
    break
  left[i]=b+sent-u;add('reading_log',i,date,b,u,left[i])
  if left[i]<2000:add('alert_event',i,date,2000-left[i])
 for h in range(1,6):
  for g in range(1,4):add('output_log',(h-1)*3+g,date,loads.get((h,g),0))
print(sum(map(len,D.values())),[(t,len(v)) for t,v in D.items() if len(v)<10],max(x[-1] for x in D['output_log']))
with (P/'02_data.sql').open('w') as out:
 out.write(use)
 for t,rows in D.items():
  for i in range(0,len(rows),500):
   out.write('INSERT INTO '+t+' VALUES\n'+',\n'.join(str(x).replace('None','NULL') for x in rows[i:i+500])+';\n')
json.dump([S,edges,U,{k:len(v) for k,v in D.items()}],open('meta.json','w'))

