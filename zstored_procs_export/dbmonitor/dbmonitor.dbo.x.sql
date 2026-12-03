-- Database: dbmonitor
-- Schema: dbo
-- Procedure: x

create proc x as
select distinct "MAP_POLICY_DIRECT"."ASSRD_CD" AS "Assured_Code", "MAP_POLICY_DIRECT"."ASSRD_TICKER" AS "Assured_Ticker" from "EDW_PREPROD"."dbo"."MAP_POLICY_DIRECT" "MAP_POLICY_DIRECT", "EDW_PREPROD"."dbo"."ATT_PLCY_SECT_DET_EDW" "ATT_PLCY_SECT_DET_DIRECT", "EDW_PREPROD"."dbo"."ATT_COV_EDW" "ATT_PLCY_COV_DIRECT" where "ATT_PLCY_SECT_DET_DIRECT"."START_DATE" <= getdate() and "ATT_PLCY_SECT_DET_DIRECT"."END_DATE" > getdate() and "ATT_PLCY_COV_DIRECT"."START_DATE" <= getdate() and "ATT_PLCY_COV_DIRECT"."END_DATE" > getdate() and "MAP_POLICY_DIRECT"."PLCY_SECT_DET" = "ATT_PLCY_SECT_DET_DIRECT"."BE_ID" and "MAP_POLICY_DIRECT"."COV" = "ATT_PLCY_COV_DIRECT"."BE_ID"
