
CREATE VIEW premium_singapore.claim_entry 

AS
SELECT claim, clstat , entdat , entid , enttim , stcaus , stdat 
,ROW_NUMBER() OVER (partition by claim ORDER BY stdat,enttim ) AS "Row_Number"
from premium_singapore.clm102 
where stdat <= '2016-06-15 00:00:00.000'  









