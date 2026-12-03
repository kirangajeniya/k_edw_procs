CREATE VIEW dbo.V_ALLOC_GRP_CEDEDEARNPREM_ADJ AS
SELECT mappingkey, accidentyear, sum(cededearnedprem_adjusted) as grp_cededearnedprem_adj
FROM IBNR.dbo.V_ALLOC_CEDED_PREMIUM_ADJUSTED
WHERE ISNULL(commuteflag,'N')<>'Y'
GROUP BY mappingkey, accidentyear

