
CREATE VIEW premium_singapore.vw_RITYP
AS
Select
policy + '_' + CAST(rencnt AS VARCHAR(3)) AS Policy ,
csftq as typ
from
(Select	policy ,
		rencnt ,
		csftq ,
		RANK() OVER ( PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt DESC ) As current_endcnt
from	aw_src.premium_singapore.uwm200 p) a
Where 
current_endcnt = 1
and (csftq = 'F' OR csftq = 'T')

