
CREATE VIEW [premium_hongkong].[vw_RITYP_IN] AS
SELECT	DISTINCT 
		policy,
		class,
		ProductGroupCode
FROM
(
SELECT 
policy + '_' + CAST(rencnt AS VARCHAR(3)) AS Policy,
class,
map.ProductGroupCode,
RANK() OVER ( PARTITION BY policy,rencnt ORDER BY endcnt DESC ) AS current_endcnt
FROM 
AW_SRC.premium_hongkong.uwm120 cls
INNER JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB MAP ON MAP.SectionCode=cls.class
) AS a
WHERE current_endcnt = 1 

