
CREATE VIEW premium_hongkong.claim_entry 

AS
SELECT claim, clstat , entdat , entid , enttim , stcaus , stdat 
,ROW_NUMBER() OVER (partition by claim ORDER BY stdat,enttim ) AS "Row_Number"
from premium_hongkong.clm102 
where stdat < '2016-07-01 00:00:00.000'   




