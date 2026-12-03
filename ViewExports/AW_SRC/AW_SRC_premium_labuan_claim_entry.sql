
CREATE VIEW premium_labuan.claim_entry 

AS
SELECT claim, clstat , entdat , entid , enttim , stcaus , stdat 
,ROW_NUMBER() OVER (partition by claim ORDER BY stdat,enttim ) AS "Row_Number"
from premium_labuan.clm102 
where stdat <= '2016-05-21 00:00:00.000'  


