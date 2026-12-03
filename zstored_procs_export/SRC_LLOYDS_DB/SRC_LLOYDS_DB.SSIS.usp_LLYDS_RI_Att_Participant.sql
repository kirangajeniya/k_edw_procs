-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Att_Participant


CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_Att_Participant]
AS
BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RI_Participant
* Parameters: None			
* Purpose:	Get Lloyds participant information in ATT_PART_EDW and MAP_PARTICIPANT_EDW
* Created By: rmotiani
* Created On: 07/24/2009
* Modification History:
* 11/20/2013 - mas - modified ATT_PART_EDW insert to be column specific
  **    06/29/2015  Robert Mc Gonigle  Moved code that effects openbox data in
  **                                   edw_preprod.dbo.map_participant_edw
  **                                   from SRC_DRW_DB.SSIS.usp_DRW_RI_Trx to this proc.
  **                                   AccuRev 1527, INC0215860, CCB #5266.
*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Participant'


IF EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.ATT_PART_EDW
WHERE BE_ID LIKE 'LR%')

BEGIN

DELETE FROM EDW_PREPROD.dbo.ATT_PART_EDW
WHERE BE_ID LIKE 'LR%'

END

INSERT INTO EDW_PREPROD.dbo.ATT_PART_EDW
([BE_ID]
      ,[START_DATE]
      ,[END_DATE]
      ,[BE_NAME]
      ,[PART_CD]
      ,[PART_REG]
      ,[PART_CTRY]
      ,[PART_ST]
      ,[PART_NAIC]
      ,[PART_LEGAL_NM]
      ,[PART_ADDR_NM]
      ,[PART_ADDR]
      ,[PART_POSTAL_CD]
      ,[PART_FORTUNE_500]
      ,[PART_MKT_CAP]
      ,[PART_ANN_REV]
      ,[PART_D_AND_B]
      ,[PART_PHONE_NER]
      ,[PARTT_FAX_NBR]
      ,[PART_TICKER]
      ,[PART_AM_BEST])
SELECT DISTINCT
	'LR' + CAST(PRIS.i1_c_obxprt AS VARCHAR(20)) AS BE_ID,
	CAST('01/01/1753' AS DATETIME) AS START_DATE,
	CAST('12/31/9999' AS DATETIME) AS END_DATE,
	CAST(PRIS.i1_t_name_search AS VARCHAR(255)) AS BE_NAME,
	'LR' + CAST(PRIS.i1_c_obxprt AS VARCHAR(255)) AS PART_CD,
	CAST(Comp.DomicileRegion AS VARCHAR(255)) AS PART_REG,
	CAST(Comp.DomicileCountry AS VARCHAR(255)) AS PART_CTRY,
	CAST(Comp.DomicileState AS VARCHAR(255)) AS PART_ST,
	CAST(Comp.NAIC AS VARCHAR(255)) AS PART_NAIC,
	CAST(PRIS.i1_t_name_search AS VARCHAR(255)) AS PART_LEGAL_NM,
	CAST(PRIS.i1_t_name_search  AS VARCHAR(255)) AS PART_ADDR_NM,
	CAST(Comp.Address AS VARCHAR(255)) AS PART_ADDR,
	CAST(Comp.PostalCode AS VARCHAR(255)) AS PART_POSTAL_CD,
	CAST(Comp.Fortune500 AS VARCHAR(255)) AS PART_FORTUNE_500,
	CAST(Comp.MarketCapital AS VARCHAR(255)) AS PART_MKT_CAP,
	CAST(Comp.AnnualRevenue AS VARCHAR(255)) AS PART_ANN_REV,
	CAST(Comp.DunnandBradstreetNumber AS VARCHAR(255)) AS PART_D_AND_B,
	CAST(Comp.PhoneNumber AS VARCHAR(255)) AS PART_PHONE_NER,
	CAST(Comp.FaxNumber AS VARCHAR(255)) AS PART_FAX_NBR,
	CAST(Comp.Ticker AS VARCHAR(255)) AS PART_TICKER,
	CAST(Comp.AMBestRating AS VARCHAR(255)) AS PART_AM_BEST 

FROM
	SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS_RI RI
	JOIN SRC_LLOYDS_DB.dbo.i1_1_partner PRIS
	ON RI.ParticipantNumber=PRIS.i1_c_obxprt
	LEFT JOIN SRC_LLOYDS_DB.dbo.Contact C
	ON C.sBrokerCode=PRIS.i1_c_prt_cd1
	LEFT JOIN EDW_Staging.dbo.STG_CBE_Company_LLYDS Comp
	ON C.lContactKey=Comp.lContactKey
	
	
	
IF EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW
WHERE BE_ID LIKE 'LR%')

BEGIN

DELETE FROM EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW
WHERE BE_ID LIKE 'LR%'

END

INSERT INTO EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW
(BE_ID, START_DATE, END_DATE, PART, PART_NAME, PART_CD, 
PART_CTRY, PART_MKT_CAP, PART_ADDR_NM, PART_NAIC, 
PARTT_FAX_NBR, PART_ST, PART_ADDR, PART_D_AND_B, PART_REG, 
PART_ANN_REV, PART_AM_BEST, PART_FORTUNE_500, PART_POSTAL_CD, 
PART_LEGAL_NM, PART_PHONE_NER, PART_TICKER)

SELECT DISTINCT
	'LR' + CAST(PRIS.i1_c_obxprt AS VARCHAR(20)) AS BE_ID,
	CAST('01/01/1753' AS DATETIME) AS START_DATE,
	CAST('12/31/9999' AS DATETIME) AS END_DATE,
	'LR' + CAST(PRIS.i1_c_obxprt AS VARCHAR(255)) AS PART,
	CAST(PRIS.i1_t_name_search AS VARCHAR(255)) AS PART_NAME,
	'LR' + CAST(PRIS.i1_c_obxprt AS VARCHAR(255)) AS PART_CD,
	CAST(Comp.DomicileCountry AS VARCHAR(255)) AS PART_CTRY,
	CAST(Comp.MarketCapital AS VARCHAR(255)) AS PART_MKT_CAP,
	CAST(PRIS.i1_t_name_search AS VARCHAR(255)) AS PART_ADDR_NM,
	CAST(Comp.NAIC AS VARCHAR(255)) AS PART_NAIC,
	CAST(Comp.FaxNumber AS VARCHAR(255)) AS PART_FAX_NBR,
	CAST(Comp.AddressLine1 AS VARCHAR(255)) AS PART_ST,
	CAST(Comp.Address AS VARCHAR(255)) AS PART_ADDR,
	CAST(Comp.DunnandBradstreetNumber AS VARCHAR(255)) AS PART_D_AND_B,
	CAST(Comp.DomicileRegion AS VARCHAR(255)) AS PART_REG,
	CAST(Comp.AnnualRevenue AS VARCHAR(255)) AS PART_ANN_REV,
	CAST(Comp.AMBestRating AS VARCHAR(255)) AS PART_AM_BEST, 
	CAST(Comp.Fortune500 AS VARCHAR(255)) AS PART_FORTUNE_500,
	CAST(Comp.PostalCode AS VARCHAR(255)) AS PART_POSTAL_CD,
	CAST(PRIS.i1_t_name_search  AS VARCHAR(255)) AS PART_LEGAL_NM,
	CAST(Comp.PhoneNumber AS VARCHAR(255)) AS PART_PHONE_NER,
	CAST(Comp.Ticker AS VARCHAR(255)) AS PART_TICKER
FROM
	SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS_RI RI
	JOIN SRC_LLOYDS_DB.dbo.i1_1_partner PRIS
	ON RI.ParticipantNumber=PRIS.i1_c_obxprt
	LEFT JOIN SRC_LLOYDS_DB.dbo.Contact C
	ON C.sBrokerCode=PRIS.i1_c_prt_cd1
	LEFT JOIN EDW_Staging.dbo.STG_CBE_Company_LLYDS Comp
	ON C.lContactKey=Comp.lContactKey


/*
(start) code moved from SRC_DRW_DB.SSIS.usp_DRW_RI_Trx
*/				


--update security codes in map_participant_edw to use the OB securitys rather than keys e.g AON001 rather than LR02994838
                UPDATE  edw_preprod.dbo.map_participant_edw
                SET     part_cd = d.i1_c_prt_cd1
                FROM    edw_preprod.dbo.map_participant_edw mp
                        INNER JOIN SRC_LLOYDS_DB.dbo.i1_1_partner d ON RIGHT(mp.be_id,
                                                              LEN(mp.be_id)
                                                              - 2) = d.i1_c_obxprt
                WHERE   mp.be_id LIKE 'LR%'

/*
(end) code moved from SRC_DRW_DB.SSIS.usp_DRW_RI_Trx
*/			


EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Participant' 


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END









