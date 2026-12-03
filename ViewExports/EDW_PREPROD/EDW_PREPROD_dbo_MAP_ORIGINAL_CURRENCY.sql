
-- drop view dbo.MAP_ORIGINAL_CURRENCY
CREATE view [dbo].[MAP_ORIGINAL_CURRENCY]
as

select 
BE_ID,
START_DATE,
END_DATE,
ORIG_CURR,
ORIG_CURR_NAME,
case when mp.ISOCurrencyCode is null then mk.ORIG_CURR_CD else mp.ISOCurrencyCode collate database_default end as ORIG_CURR_CD,
mk.ORIG_CURR_CD as OLD_ORIG_CURR_CD
from EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY_KAL mk -- 
left outer join DM_Datastandard.Procede.CurrencyMap_Genius mp
on mk.ORIG_CURR_CD = mp.GENIUSCurrencyCode collate database_default




