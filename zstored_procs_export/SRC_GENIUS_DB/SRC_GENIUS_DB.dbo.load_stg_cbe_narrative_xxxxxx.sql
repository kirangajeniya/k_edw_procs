-- Database: SRC_GENIUS_DB
-- Schema: dbo
-- Procedure: load_stg_cbe_narrative_xxxxxx


CREATE PROC [dbo].[load_stg_cbe_narrative_xxxxxx]
AS 
BEGIN 

SET NOCOUNT ON 

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'dbo.load_stg_cbe_narrative' 

    IF EXISTS ( SELECT  *
                    FROM    [EDW_Staging].dbo.sysobjects
                    WHERE   [name] = 'STG_CBE_Narrative_tmp' ) 
DROP TABLE [EDW_Staging].[dbo].STG_CBE_Narrative_tmp
            
    IF EXISTS ( SELECT  *
                    FROM    [EDW_Staging].dbo.sysobjects
                    WHERE   [name] = 'MAP_ZNNRDF00_NarrativeLine_TEMP' ) 
DROP TABLE [EDW_Staging].[dbo].[MAP_ZNNRDF00_NarrativeLine_TEMP]

    IF EXISTS ( SELECT  *
                    FROM    [EDW_Staging].dbo.sysobjects
                    WHERE   [name] = 'MAP_ZNNRDF00_NarrativeLine_TEMP2' ) 
DROP TABLE [EDW_Staging].[dbo].[MAP_ZNNRDF00_NarrativeLine_TEMP2]

CREATE TABLE EDW_Staging.dbo.STG_CBE_Narrative_tmp (
	[NarrativeGroupCode] [int] NOT NULL,
	[NarrativeFileTypeCode] [varchar](1) NULL,
	[NarrativeFileType] [varchar](15) NULL,
	[DocumentPath] [varchar](50) NULL,
	[NarrativeText] [varchar](7500) NULL
) ON [PRIMARY]

  CREATE TABLE EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP
	(
	NRNRSQ int NULL,
	NRNRGU NUMERIC (9,0)  NOT NULL ,
	NRNRNR varchar(800) NULL 
	)

  CREATE TABLE EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP2
	(
	NRNRGU NUMERIC (9,0)  NOT NULL ,
	NRNRNR varchar(800) NULL 
	)
 
 INSERT INTO EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP
  SELECT CAST(NRNRSQ AS INT), NRNRGU, NRNRNR FROM SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine

  INSERT INTO EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP2
  SELECT t.nrnrGU,
    rtrim(T.nrnrnr) + ' ' + 
    rtrim(IsNull(T1.nrnrnr,''))+' '+
    rtrim(IsNull(T2.nrnrnr,''))+' '+
    rtrim(IsNull(T3.nrnrnr,'')) as nrnrnr
  from EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP T
    left join EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP T1 on T.NRNRGU=T1.NRNRGU
       AND T1.nrnrsq=T.nrnrsq+1
    left join EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP T2 on T.NRNRGU=T2.NRNRGU
       AND T2.nrnrsq=T1.nrnrsq +1
    left join EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP T3 on T.NRNRGU=T3.NRNRGU
       AND T3.NRNRSQ=T2.NRNRSQ+1
  WHERE T.nrnrsq in 
    (select min(TT.NRNRSQ) from EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP TT where 
        TT.NRNRNR=T.NRNRNR)
  AND T.NRNRSQ = 1

  INSERT INTO EDW_Staging.dbo.STG_CBE_Narrative_tmp
  SELECT DISTINCT
  tblNarGr.NGNRGU, -- NarrativeGroupCode
--tblNarGr.NGNRFT,  -- narrativefiletypecode
CASE tblNarGr.NGNRFT 
  WHEN '' THEN '0'
  WHEN'1' THEN '1' END, -- narrativefiletype

  CASE tblNarGr.NGNRFT 
  WHEN '' THEN 'AS400 Narrative'
  WHEN'1' THEN 'PC Narrative' END as NGNRFT, -- narrativefiletype
  case tblNarGr.NGDCPT 
when '                                                  ' then 'Uncoded' 
else tblNarGr.NGDCPT end, -- doc path
replace(replace(replace(replace(REPLACE(isnull(case tblNarLine.NRNRNR when  '.   ' then 'Uncoded' else tblNarLine.NRNRNR end,'Uncoded'),',',''),'"',''),':',''),';',''),char(13),'')
--  isnull(case tblNarLine.NRNRNR when  '.   ' then 'Uncoded' else tblNarLine.NRNRNR end,'Uncoded') -- narrativetext
  FROM SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup tblNarGr
  LEFT OUTER JOIN EDW_Staging.dbo.MAP_ZNNRDF00_NarrativeLine_TEMP2 tblNarLine
    ON tblNarGr.NGNRGU = tblNarLine.NRNRGU
-- 08-Sep-2008
-- Tom Quinn
-- added Genius Narrative Change tracking table GENZNNRCHG as set up by Bill Gravelle
-- this table tracks narratives which have changed, allowing CDC only load
where tblNarGr.NGNRGU in (
SELECT NRNRGU FROM SRC_GENIUS_DB.dbo.GENZNNRCHG cdc
where cdc.collectiondate >= CONVERT(datetime,
                          (SELECT     etlData
                            FROM          EDW_STAGING.dbo._ETLControl
                            WHERE      etlKey = 'CDC_Date'))
)
INSERT INTO EDW_Staging.dbo.STG_CBE_Narrative_tmp
                      (NarrativeGroupCode, NarrativeFileTypeCode, NarrativeFileType, DocumentPath, NarrativeText)
VALUES     ('-9999', '', 'Uncoded', '', 'Uncoded')  

DROP TABLE [EDW_Staging].[dbo].[STG_CBE_Narrative];
EXEC sp_rename 'STG_CBE_Narrative_tmp', 'STG_CBE_Narrative'


EXEC etl.audit.log_isql_etl_end @ps_table_name = 'dbo.load_stg_cbe_narrative' 

-- select * from STG_CBE_Narrative

END
