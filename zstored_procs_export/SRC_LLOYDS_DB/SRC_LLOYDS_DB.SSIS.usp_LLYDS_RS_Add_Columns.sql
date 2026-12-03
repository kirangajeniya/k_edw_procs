-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RS_Add_Columns


CREATE PROCEDURE SSIS.usp_LLYDS_RS_Add_Columns
 
AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RS_Add_Columns
* Parameters: None
*			
*  
* Purpose:	Adds Columns to result sets
*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

1/8/13	rmm		removed index NCL_RS_DIRECT_UNDERWRITING_CLM_SECT_OID from RS DIRECT UW
2/28/13	tap		add solvency_II_regulatory_key column to RS_RI_ACCT & RS_RI_CLAIMS
*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)='',@vsSQL AS NVARCHAR(MAX)

BEGIN TRY



/***************
ADD columns to RS_RI_Acct
****************/

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='SIGN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD SIGN_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='ACTL_SGN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD ACTL_SGN_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='ACTL_SGN_ORDER_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD ACTL_SGN_ORDER_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the deduction percentage



IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='NET_WRTN_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD NET_WRTN_PREM NUMERIC(20,2) DEFAULT 0.00 NOT NULL ---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='NET_WRTN_PREM_USD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD NET_WRTN_PREM_USD NUMERIC(20,2) DEFAULT 0.00 NOT NULL ---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='SECTION_STATUS')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD SECTION_STATUS VARCHAR(50) DEFAULT 'Written' NOT NULL ---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='PREMIUM_TYPE')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD PREMIUM_TYPE CHAR(1) DEFAULT 'S' NOT NULL ---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='REV_CD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD REV_CD VARCHAR(10)---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_ACCT') and name='LOB_NAME')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT ADD LOB_NAME VARCHAR(100) DEFAULT 'Uncoded' NOT NULL --- LOB for TIRS

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='PremiumFlag')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD PremiumFlag CHAR(1)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='ProRataFlag')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD ProRataFlag CHAR(1)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_ACCT') and name='MainChildFlag')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_ACCT ADD MainChildFlag bit

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='BYLINE_KEY_ORIGINAL')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD BYLINE_KEY_ORIGINAL VARCHAR(255)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='BLENDED_EXCH_RATE')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD BLENDED_EXCH_RATE numeric(20,8)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='RISK_LOC_CNTRY')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD RISK_LOC_CNTRY VARCHAR(200)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='EARNED_PREM_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD EARNED_PREM_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='UNERND_PREM_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD UNERND_PREM_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='WRTN_PREM_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD WRTN_PREM_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='OTHR_EXPNS_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD OTHR_EXPNS_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='TAX_NON_REFUND_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD TAX_NON_REFUND_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='TIRS_ACCT_BRKRG_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD TIRS_ACCT_BRKRG_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='COMM_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD COMM_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='DAC_ASST_BLENDED_USD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD DAC_ASST_BLENDED_USD NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='UEPR_ORIG_VIEW')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD UEPR_ORIG_VIEW NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='DAC_ASST_ORIG_VIEW')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD DAC_ASST_ORIG_VIEW NUMERIC(20,2)

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_Acct') and name='ACCT_PERIOD')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct ADD ACCT_PERIOD DATETIME

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_ACCT') and name='ACCT_RGTN_DAY')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_ACCT ADD ACCT_RGTN_DAY DATETIME

IF NOT exists (select * from edw_preprod.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.WHSUSR.RS_RI_ACCT') and name='ACCT_RGTN_DAY_NEW')
ALTER TABLE EDW_PREPROD.WHSUSR.RS_RI_ACCT ADD ACCT_RGTN_DAY_NEW DATETIME

IF NOT EXISTS (SELECT *	FROM edw_preprod.dbo.syscolumns	WHERE id=OBJECT_ID('EDW_PREPROD.whsusr.RS_RI_ACCT') AND name = 'solvency_II_regulatory_key' ) 
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_ACCT add solvency_II_regulatory_key INT NULL

IF NOT EXISTS ( SELECT  *
				FROM    EDW_PREPROD.sys.stats
				WHERE   name = 'missing_stats_LOB_NAME' AND object_id = OBJECT_ID('edw_preprod.whsusr.RS_RI_ACCT') ) 
	CREATE STATISTICS missing_stats_LOB_NAME ON edw_preprod.whsusr.RS_RI_ACCT (LOB_NAME)

/***************
ADD columns to RS_RI_CLAIMS
****************/

IF NOT EXISTS ( SELECT  * FROM edw_preprod.dbo.syscolumns WHERE id=OBJECT_ID('EDW_PREPROD.whsusr.RS_RI_CLAIMS') AND name = 'solvency_II_regulatory_key') 
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_CLAIMS add solvency_II_regulatory_key INT NULL

IF NOT EXISTS ( SELECT  *
				FROM    EDW_PREPROD.sys.stats
				WHERE   name = 'missing_stats_CLM_TXN_OID' AND object_id = OBJECT_ID('edw_preprod.whsusr.RS_RI_CLAIMS') ) 
	CREATE STATISTICS missing_stats_CLM_TXN_OID ON edw_preprod.whsusr.RS_RI_CLAIMS (CLM_TXN_OID)

IF NOT EXISTS ( SELECT  *
				FROM    EDW_PREPROD.sys.stats
				WHERE   name = 'missing_stats_CNTRCT_SEC_OID' AND object_id = OBJECT_ID('edw_preprod.whsusr.RS_RI_CLAIMS') ) 
	CREATE STATISTICS missing_stats_CNTRCT_SEC_OID ON edw_preprod.whsusr.RS_RI_CLAIMS (CNTRCT_SEC_OID)
				
END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

