-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_tds_ri_acct


--EXEC [EDW_Staging].[tirs].[usp_load_tds_ri_acct]  -- 4 minutes
--SELECT COUNT(*) FROM [EDW_Staging].[tirs].[tds_ri_acct]  -- 1,888,266

CREATE PROCEDURE [tirs].[usp_load_tds_ri_acct]  -- 2 mins runtime
AS

SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;

  /*
		Declare @NumberOfdays int
		Set @NumberOfDays=(SELECT	control_value_int 
							FROM	EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name='edw2_tirs_days_to_stage');
  

		Declare @ri_att_date datetime
		Set @ri_att_date = (SELECT control_value_date 
							FROM EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name = 'ri_att_date');
*/

--change data capture block
	DECLARE @cdc_date DATE = (SELECT DATEADD(DAY,-2,etldata) FROM EDW_Staging.._ETLControl WHERE etlkey = 'tirs_cdc_date')

    IF EXISTS ( SELECT  *
                  FROM    tempdb.dbo.sysobjects
                  WHERE   id = OBJECT_ID('tempdb.dbo.#TDS_RI_ACCT_CDC') )
      DROP TABLE #TDS_RI_ACCT_CDC;

		SELECT DISTINCT byline_key
		INTO #TDS_RI_ACCT_CDC
		FROM (-- byline_key not found in dest
			SELECT src.BYLINE_KEY
			FROM   src_tirs_db.dbo.EDW_ACCTS_MasterView src
			LEFT JOIN EDW_PREPROD.WHSUSR.RS_RI_ACCT dest ON CAST(src.byline_key AS VARCHAR(30)) = dest.BYLINE_KEY  
			WHERE dest.source_key = 4 AND dest.BYLINE_KEY IS NULL 

			UNION ALL 
			-- docnumber not found in dest
			SELECT src.BYLINE_KEY
			FROM   src_tirs_db.dbo.EDW_ACCTS_MasterView src
			LEFT JOIN EDW_PREPROD.WHSUSR.RS_RI_ACCT dest ON CAST(src.doc_no AS VARCHAR(30)) = dest.DOCUMENT_NUMBER 
			WHERE dest.source_key = 4 AND dest.DOCUMENT_NUMBER IS NULL 

			UNION ALL 
			-- changed mod or touch date in src
			SELECT BYLINE_KEY
			FROM         src_tirs_db.dbo.EDW_ACCTS_MasterView
			WHERE lastmod_dt >= @cdc_date OR touch_dt >= @cdc_date
		) cdc


    IF EXISTS ( SELECT  *
                  FROM    tempdb.dbo.sysobjects
                  WHERE   id = OBJECT_ID('tempdb.dbo.#tds_ri_acct_summed') )
      DROP TABLE #tds_ri_acct_summed;

        CREATE TABLE #tds_ri_acct_summed(
	        [DOC_NBR] [varchar](50) ,
	        [INV_NBR] [varchar](50) ,
	        [CNTRCT_NBR] [varchar](30) ,
          [CNTRCT_NBR_ASSUMED] [varchar](30) ,
          [CNTRCT_NBR_CEDED] [varchar](30) ,
	        [ORG_CURR_CD] [varchar](50) ,
	        [STLMT_CURR_CD] [varchar](50) ,
	        [DOC_TYP_CD] [varchar](50) ,
	        [CRTD_USR_ID] [varchar](50) ,
	        [PERM_USR_ID] [varchar](50) ,
	        [LAST_MOD_USR_ID] [varchar](50) ,
	        [NET_BAL_AMT_ORIG] [decimal](20, 2) ,--decimal start
	        [NET_BAL_AMT_USD] [decimal](20, 2) ,
	        [UNPD_AMT_ORIG] [decimal](20, 2) ,
	        [UNPD_AMT_USD] [decimal](20, 2) ,
	        [STLMT_BAL] [decimal](20, 2) ,
	        [WRTN_PREM] [decimal](20, 2) ,
	        [BRKRG] [decimal](20, 2) ,
	        [COM_TOT] [decimal](20, 2) ,
	        [CASH_LOSS_ADV_AMT] [decimal](20, 2) ,
	        [CASH_LOSS_REFUND] [decimal](20, 2) ,
	        [COMM] [decimal](20, 2) ,
	        [DAC_ASST] [decimal](20, 2) ,
	        [OTHR_EXPNS] [decimal](20, 2) ,
	        [PROV_COMM] [decimal](20, 2) ,
	        [SLDNG_SCL_COMM] [decimal](20, 2) ,
	        [OVR_COMM] [decimal](20, 2) ,
	        [DEFRD_COMM] [decimal](20, 2) ,
	        [PROFIT_COMM_PAID] [decimal](20, 2) ,
	        [NO_CLM_RBT] [decimal](20, 2) ,
	        [MATH_RESRV] [decimal](20, 2) ,
	        [ANUT_RESRV] [decimal](20, 2) ,
	        [LOB_TOT] [decimal](20, 2) ,
	        [FND_HELD_PREM] [decimal](20, 2) ,
	        [FND_HELP_LOSS] [decimal](20, 2) ,
	        [FND_RLSD_PREM] [decimal](20, 2) ,
	        [FND_RLSD_LOSS] [decimal](20, 2) ,
	        [INTR_FND_GRSS] [decimal](20, 2) ,
	        [INTR_FND_NET] [decimal](20, 2),
	        [TAX_REFUND] [decimal](20, 2) ,
	        [TAX_NON_REFUND] [decimal](20, 2) ,
	        [DEFRD_WTHLD] [decimal](20, 2) ,
	        [DEFRD_RELSD] [decimal](20, 2) ,
	        [PREM_PORT_IN] [decimal](20, 2) ,
	        [PREM_PORT_OUT] [decimal](20, 2) ,
	        [LOSS_PORT_IN] [decimal](20, 2),
	        [LOSS_PORT_OUT] [decimal](20, 2) ,
	        [COM_ACCT_LOSS_REFUND] [decimal](20, 2) ,
	        [EXCH_DIFF] [decimal](20, 2) ,
	        [ZRCH_IBNR] [decimal](20, 2) ,
	        [ZRCH_CONTG_FND] [decimal](20, 2) ,
	        [LAE] [decimal](20, 2) ,
	        [LOSS_PAID] [decimal](20, 2) ,
	        [LOSS_EXP_PAID] [decimal](20, 2),
	        [OS_LOSS] [decimal](20, 2) ,
	        [OS_LOSS_EXP] [decimal](20, 2) ,
	        [RPRT_IBNR] [decimal](20, 2) ,
	        [PREM_TAX] [decimal](20, 2) ,
	        [UNERND_PREM] [decimal](20, 2) ,--decimal end
	        [REGT_DT] [VARCHAR](10) ,
	        [ACCNT_FRM_DT] [VARCHAR](10) ,
	        [ACCNT_TO_DT] [VARCHAR](10) ,
	        [DUE_DT] [VARCHAR](10) ,
	        [RECV_DT] [VARCHAR](10) ,
	        [CRTD_DT] [VARCHAR](10) ,
	        [PERM_DT] [VARCHAR](10) ,
	        [LAST_MOD_DT] [VARCHAR](10) ,
	        [BYLINE_KEY] [varchar](50) ,
	        [EARNED_PREM] [decimal](20, 2) ,--decimal start
	        [ULT_PREM] [decimal](20, 2) ,
	        [BEG_IBNR] [decimal](20, 2),
	        [END_IBNR] [decimal](20, 2) ,
	        [WRTN_PREM_USD] [decimal](20, 2) ,
	        [BRKRG_USD] [decimal](20, 2) ,
	        [COM_TOT_USD] [decimal](20, 2) ,
	        [CASH_LOSS_ADV_AMT_USD] [decimal](20, 2) ,
	        [CASH_LOSS_REFUND_USD] [decimal](20, 2) ,
	        [COMM_USD] [decimal](20, 2) ,
	        [DAC_ASST_USD] [decimal](20, 2) ,
	        [OTHR_EXPNS_USD] [decimal](20, 2) ,
	        [PROV_COMM_USD] [decimal](20, 2) ,
	        [SLDNG_SCL_COMM_USD] [decimal](20, 2) ,
	        [OVR_COMM_USD] [decimal](20, 2) ,
	        [DEFRD_COMM_USD] [decimal](20, 2) ,
	        [PROFIT_COMM_PAID_USD] [decimal](20, 2) ,
	        [NO_CLM_RBT_USD] [decimal](20, 2) ,
	        [MATH_RESRV_USD] [decimal](20, 2) ,
	        [ANUT_RESRV_USD] [decimal](20, 2) ,
	        [LOB_TOT_USD] [decimal](20, 2) ,
	        [FND_HELD_PREM_USD] [decimal](20, 2) ,
	        [FND_HELP_LOSS_USD] [decimal](20, 2) ,
	        [FND_RLSD_PREM_USD] [decimal](20, 2) ,
	        [FND_RLSD_LOSS_USD] [decimal](20, 2) ,
	        [INTR_FND_GRSS_USD] [decimal](20, 2) ,
	        [INTR_FND_NET_USD] [decimal](20, 2) ,
	        [TAX_REFUND_USD] [decimal](20, 2) ,
	        [TAX_NON_REFUND_USD] [decimal](20, 2) ,
	        [DEFRD_WTHLD_USD] [decimal](20, 2) ,
	        [DEFRD_RELSD_USD] [decimal](20, 2) ,
	        [PREM_PORT_IN_USD] [decimal](20, 2) ,
	        [PREM_PORT_OUT_USD] [decimal](20, 2) ,
	        [LOSS_PORT_IN_USD] [decimal](20, 2) ,
	        [LOSS_PORT_OUT_USD] [decimal](20, 2) ,
	        [COM_ACCT_LOSS_REFUND_USD] [decimal](20, 2) ,
	        [EXCH_DIFF_USD] [decimal](20, 2) ,
	        [ZRCH_IBNR_USD] [decimal](20, 2) ,
	        [ZRCH_CONTG_FND_USD] [decimal](20, 2) ,
	        [LAE_USD] [decimal](20, 2) ,
	        [LOSS_PAID_USD] [decimal](20, 2) ,
	        [LOSS_EXP_PAID_USD] [decimal](20, 2) ,
	        [OS_LOSS_USD] [decimal](20, 2) ,
	        [OS_LOSS_EXP_USD] [decimal](20, 2) ,
	        [RPRT_IBNR_USD] [decimal](20, 2) ,
	        [PREM_TAX_USD] [decimal](20, 2) ,
	        [UNERND_PREM_USD] [decimal](20, 2) ,
	        [ULT_PREM_USD] [decimal](20, 2) ,
	        [BEG_IBNR_USD] [decimal](20, 2) ,
	        [END_IBNR_USD] [decimal](20, 2) ,
	        [EARNED_PREM_USD] [decimal](20, 2) ,
	        [STLMT_BAL_USD] [decimal](20, 2) ,--decimal end
	        [REV_CD] [VARCHAR](50) ,
          LOB_NAME [VARCHAR](100) ,
	        [SECTION_STATUS] [VARCHAR](50) ,
	        [PREMIUM_TYPE] [CHAR](50)
        ) 	

INSERT INTO #tds_ri_acct_summed (
            [DOC_NBR]
           ,[INV_NBR]
           ,[CNTRCT_NBR]
           ,[CNTRCT_NBR_ASSUMED]
           ,[CNTRCT_NBR_CEDED]
           ,[ORG_CURR_CD]
           ,[STLMT_CURR_CD]
           ,[DOC_TYP_CD]
           ,[CRTD_USR_ID]
           ,[PERM_USR_ID]
           ,[LAST_MOD_USR_ID]
           ,[NET_BAL_AMT_ORIG]
           ,[NET_BAL_AMT_USD]
           ,[UNPD_AMT_ORIG]
           ,[UNPD_AMT_USD]
           ,[STLMT_BAL]
           ,[WRTN_PREM]
           ,[BRKRG]
           ,[COM_TOT]
           ,[CASH_LOSS_ADV_AMT]
           ,[CASH_LOSS_REFUND]
           ,[COMM]
           ,[DAC_ASST]
           ,[OTHR_EXPNS]
           ,[PROV_COMM]
           ,[SLDNG_SCL_COMM]
           ,[OVR_COMM]
           ,[DEFRD_COMM]
           ,[PROFIT_COMM_PAID]
           ,[NO_CLM_RBT]
           ,[MATH_RESRV]
           ,[ANUT_RESRV]
           ,[LOB_TOT]
           ,[FND_HELD_PREM]
           ,[FND_HELP_LOSS]
           ,[FND_RLSD_PREM]
           ,[FND_RLSD_LOSS]
           ,[INTR_FND_GRSS]
           ,[INTR_FND_NET]
           ,[TAX_REFUND]
           ,[TAX_NON_REFUND]
           ,[DEFRD_WTHLD]
           ,[DEFRD_RELSD]
           ,[PREM_PORT_IN]
           ,[PREM_PORT_OUT]
           ,[LOSS_PORT_IN]
           ,[LOSS_PORT_OUT]
           ,[COM_ACCT_LOSS_REFUND]
           ,[EXCH_DIFF]
           ,[ZRCH_IBNR]
           ,[ZRCH_CONTG_FND]
           ,[LAE]
           ,[LOSS_PAID]
           ,[LOSS_EXP_PAID]
           ,[OS_LOSS]
           ,[OS_LOSS_EXP]
           ,[RPRT_IBNR]
           ,[PREM_TAX]
           ,[UNERND_PREM]
           ,[REGT_DT]
           ,[ACCNT_FRM_DT]
           ,[ACCNT_TO_DT]
           ,[DUE_DT]
           ,[RECV_DT]
           ,[CRTD_DT]
           ,[PERM_DT]
           ,[LAST_MOD_DT]
           ,[BYLINE_KEY]
           ,[EARNED_PREM]
           ,[ULT_PREM]
           ,[BEG_IBNR]
           ,[END_IBNR]
           ,[WRTN_PREM_USD]
           ,[BRKRG_USD]
           ,[COM_TOT_USD]
           ,[CASH_LOSS_ADV_AMT_USD]
           ,[CASH_LOSS_REFUND_USD]
           ,[COMM_USD]
           ,[DAC_ASST_USD]
           ,[OTHR_EXPNS_USD]
           ,[PROV_COMM_USD]
           ,[SLDNG_SCL_COMM_USD]
           ,[OVR_COMM_USD]
           ,[DEFRD_COMM_USD]
           ,[PROFIT_COMM_PAID_USD]
           ,[NO_CLM_RBT_USD]
           ,[MATH_RESRV_USD]
           ,[ANUT_RESRV_USD]
           ,[LOB_TOT_USD]
           ,[FND_HELD_PREM_USD]
           ,[FND_HELP_LOSS_USD]
           ,[FND_RLSD_PREM_USD]
           ,[FND_RLSD_LOSS_USD]
           ,[INTR_FND_GRSS_USD]
           ,[INTR_FND_NET_USD]
           ,[TAX_REFUND_USD]
           ,[TAX_NON_REFUND_USD]
           ,[DEFRD_WTHLD_USD]
           ,[DEFRD_RELSD_USD]
           ,[PREM_PORT_IN_USD]
           ,[PREM_PORT_OUT_USD]
           ,[LOSS_PORT_IN_USD]
           ,[LOSS_PORT_OUT_USD]
           ,[COM_ACCT_LOSS_REFUND_USD]
           ,[EXCH_DIFF_USD]
           ,[ZRCH_IBNR_USD]
           ,[ZRCH_CONTG_FND_USD]
           ,[LAE_USD]
           ,[LOSS_PAID_USD]
           ,[LOSS_EXP_PAID_USD]
           ,[OS_LOSS_USD]
           ,[OS_LOSS_EXP_USD]
           ,[RPRT_IBNR_USD]
           ,[PREM_TAX_USD]
           ,[UNERND_PREM_USD]
           ,[ULT_PREM_USD]
           ,[BEG_IBNR_USD]
           ,[END_IBNR_USD]
           ,[EARNED_PREM_USD]
           ,[STLMT_BAL_USD]
           ,[REV_CD]
           ,LOB_NAME
           ,[SECTION_STATUS]
           ,[PREMIUM_TYPE]
           )
SELECT      [DOC_NBR]
           ,[INV_NBR]
           ,[CNTRCT_NBR]
           ,[CNTRCT_NBR_ASSUMED] -- logic in underlying view - if ceded then null, else CNTRCT_NBR
           ,[CNTRCT_NBR_CEDED]
           ,[ORG_CURR_CD]
           ,[STLMT_CURR_CD]
           ,[DOC_TYP_CD]
           ,[CRTD_USR_ID]
           ,[PERM_USR_ID]
           ,[LAST_MOD_USR_ID]
           ,SUM(NET_BAL_AMT_ORIG)
           ,SUM(NET_BAL_AMT_USD)
           ,SUM(UNPD_AMT_ORIG)
           ,SUM(UNPD_AMT_USD)
           ,SUM(STLMT_BAL)
           ,SUM(WRTN_PREM)
           ,SUM(BRKRG)
           ,SUM(COM_TOT)
           ,SUM(CASH_LOSS_ADV_AMT)
           ,SUM(CASH_LOSS_REFUND)
           ,SUM(COMM)
           ,SUM(DAC_ASST)
           ,SUM(OTHR_EXPNS)
           ,SUM(PROV_COMM)
           ,SUM(SLDNG_SCL_COMM)
           ,SUM(OVR_COMM)
           ,SUM(DEFRD_COMM)
           ,SUM(PROFIT_COMM_PAID)
           ,SUM(NO_CLM_RBT)
           ,SUM(MATH_RESRV)
           ,SUM(ANUT_RESRV)
           ,SUM(LOB_TOT)
           ,SUM(FND_HELD_PREM)
           ,SUM(FND_HELP_LOSS)
           ,SUM(FND_RLSD_PREM)
           ,SUM(FND_RLSD_LOSS)
           ,SUM(INTR_FND_GRSS)
           ,SUM(INTR_FND_NET)
           ,SUM(TAX_REFUND)
           ,SUM(TAX_NON_REFUND)
           ,SUM(DEFRD_WTHLD)
           ,SUM(DEFRD_RELSD)
           ,SUM(PREM_PORT_IN)
           ,SUM(PREM_PORT_OUT)
           ,SUM(LOSS_PORT_IN)
           ,SUM(LOSS_PORT_OUT)
           ,SUM(COM_ACCT_LOSS_REFUND)
           ,SUM(EXCH_DIFF)
           ,SUM(ZRCH_IBNR)
           ,SUM(ZRCH_CONTG_FND)
           ,SUM(LAE)
           ,SUM(LOSS_PAID)
           ,SUM(LOSS_EXP_PAID)
           ,SUM(OS_LOSS)
           ,SUM(OS_LOSS_EXP)
           ,SUM(RPRT_IBNR)
           ,SUM(PREM_TAX)
           ,SUM(UNERND_PREM)
           ,[REGT_DT]
           ,[ACCNT_FRM_DT]
           ,[ACCNT_TO_DT]
           ,[DUE_DT]
           ,[RECV_DT]
           ,[CRTD_DT]
           ,[PERM_DT]
           ,[LAST_MOD_DT]
           ,[BYLINE_KEY]
           ,SUM(EARNED_PREM)
           ,SUM(ULT_PREM)
           ,SUM(BEG_IBNR)
           ,SUM(END_IBNR)
           ,SUM(WRTN_PREM_USD)
           ,SUM(BRKRG_USD)
           ,SUM(COM_TOT_USD)
           ,SUM(CASH_LOSS_ADV_AMT_USD)
           ,SUM(CASH_LOSS_REFUND_USD)
           ,SUM(COMM_USD)
           ,SUM(DAC_ASST_USD)
           ,SUM(OTHR_EXPNS_USD)
           ,SUM(PROV_COMM_USD)
           ,SUM(SLDNG_SCL_COMM_USD)
           ,SUM(OVR_COMM_USD)
           ,SUM(DEFRD_COMM_USD)
           ,SUM(PROFIT_COMM_PAID_USD)
           ,SUM(NO_CLM_RBT_USD)
           ,SUM(MATH_RESRV_USD)
           ,SUM(ANUT_RESRV_USD)
           ,SUM(LOB_TOT_USD)
           ,SUM(FND_HELD_PREM_USD)
           ,SUM(FND_HELP_LOSS_USD)
           ,SUM(FND_RLSD_PREM_USD)
           ,SUM(FND_RLSD_LOSS_USD)
           ,SUM(INTR_FND_GRSS_USD)
           ,SUM(INTR_FND_NET_USD)
           ,SUM(TAX_REFUND_USD)
           ,SUM(TAX_NON_REFUND_USD)
           ,SUM(DEFRD_WTHLD_USD)
           ,SUM(DEFRD_RELSD_USD)
           ,SUM(PREM_PORT_IN_USD)
           ,SUM(PREM_PORT_OUT_USD)
           ,SUM(LOSS_PORT_IN_USD)
           ,SUM(LOSS_PORT_OUT_USD)
           ,SUM(COM_ACCT_LOSS_REFUND_USD)
           ,SUM(EXCH_DIFF_USD)
           ,SUM(ZRCH_IBNR_USD)
           ,SUM(ZRCH_CONTG_FND_USD)
           ,SUM(LAE_USD)
           ,SUM(LOSS_PAID_USD)
           ,SUM(LOSS_EXP_PAID_USD)
           ,SUM(OS_LOSS_USD)
           ,SUM(OS_LOSS_EXP_USD)
           ,SUM(RPRT_IBNR_USD)
           ,SUM(PREM_TAX_USD)
           ,SUM(UNERND_PREM_USD)
           ,SUM(ULT_PREM_USD)
           ,SUM(BEG_IBNR_USD)
           ,SUM(END_IBNR_USD)
           ,SUM(EARNED_PREM_USD)
           ,SUM(STLMT_BAL_USD)
           ,NULL AS [REV_CD]
           ,tds.lob AS LOB_NAME
           ,'Written' AS [SECTION_STATUS]   -- defaulted to 'Written' in SRC_LLOYDS_DB.SSIS.usp_LLYDS_RS_Add_Columns - all TIRS records have the same value
           ,'S' AS [PREMIUM_TYPE]  -- defaulted to 'S' in SRC_LLOYDS_DB.SSIS.usp_LLYDS_RS_Add_Columns - all TIRS records have the same value
FROM SRC_TIRS_DB.SSIS.vw_TIRS_ACCT_TDS tds
WHERE BYLINE_KEY IN (SELECT BYLINE_KEY from #TDS_RI_ACCT_CDC) 
GROUP BY    DOC_NBR ,
	        INV_NBR ,
	        CNTRCT_NBR ,
            CNTRCT_NBR_ASSUMED ,
            CNTRCT_NBR_CEDED ,
	        ORG_CURR_CD ,
	        STLMT_CURR_CD ,
	        DOC_TYP_CD ,
	        CRTD_USR_ID ,
	        PERM_USR_ID ,
	        LAST_MOD_USR_ID ,
	        REGT_DT ,
	        ACCNT_FRM_DT ,
	        ACCNT_TO_DT ,
	        DUE_DT ,
	        RECV_DT ,
	        CRTD_DT ,
	        PERM_DT ,
	        LAST_MOD_DT ,
	        BYLINE_KEY ,
	        --REV_CD ,
            tds.lob 
	        --SECTION_STATUS ,
	        --PREMIUM_TYPE


TRUNCATE TABLE [tirs].[tds_ri_acct]


INSERT INTO [tirs].[tds_ri_acct]
           ([DOC_NBR]
           ,[INV_NBR]
           ,[CNTRCT_NBR]
           ,[CNTRCT_NBR_ASSUMED]
           ,[CNTRCT_NBR_CEDED]
           ,[ORG_CURR_CD]
           ,[STLMT_CURR_CD]
           ,[DOC_TYP_CD]
           ,[CRTD_USR_ID]
           ,[PERM_USR_ID]
           ,[LAST_MOD_USR_ID]
           ,[NET_BAL_AMT_ORIG]
           ,[NET_BAL_AMT_USD]
           ,[UNPD_AMT_ORIG]
           ,[UNPD_AMT_USD]
           ,[STLMT_BAL]
           ,[WRTN_PREM]
           ,[BRKRG]
           ,[COM_TOT]
           ,[CASH_LOSS_ADV_AMT]
           ,[CASH_LOSS_REFUND]
           ,[COMM]
           ,[DAC_ASST]
           ,[OTHR_EXPNS]
           ,[PROV_COMM]
           ,[SLDNG_SCL_COMM]
           ,[OVR_COMM]
           ,[DEFRD_COMM]
           ,[PROFIT_COMM_PAID]
           ,[NO_CLM_RBT]
           ,[MATH_RESRV]
           ,[ANUT_RESRV]
           ,[LOB_TOT]
           ,[FND_HELD_PREM]
           ,[FND_HELP_LOSS]
           ,[FND_RLSD_PREM]
           ,[FND_RLSD_LOSS]
           ,[INTR_FND_GRSS]
           ,[INTR_FND_NET]
           ,[TAX_REFUND]
           ,[TAX_NON_REFUND]
           ,[DEFRD_WTHLD]
           ,[DEFRD_RELSD]
           ,[PREM_PORT_IN]
           ,[PREM_PORT_OUT]
           ,[LOSS_PORT_IN]
           ,[LOSS_PORT_OUT]
           ,[COM_ACCT_LOSS_REFUND]
           ,[EXCH_DIFF]
           ,[ZRCH_IBNR]
           ,[ZRCH_CONTG_FND]
           ,[LAE]
           ,[LOSS_PAID]
           ,[LOSS_EXP_PAID]
           ,[OS_LOSS]
           ,[OS_LOSS_EXP]
           ,[RPRT_IBNR]
           ,[PREM_TAX]
           ,[UNERND_PREM]
           ,[REGT_DT]
           ,[ACCNT_FRM_DT]
           ,[ACCNT_TO_DT]
           ,[DUE_DT]
           ,[RECV_DT]
           ,[CRTD_DT]
           ,[PERM_DT]
           ,[LAST_MOD_DT]
           ,[BYLINE_KEY]
           ,[EARNED_PREM]
           ,[ULT_PREM]
           ,[BEG_IBNR]
           ,[END_IBNR]
           ,[WRTN_PREM_USD]
           ,[BRKRG_USD]
           ,[COM_TOT_USD]
           ,[CASH_LOSS_ADV_AMT_USD]
           ,[CASH_LOSS_REFUND_USD]
           ,[COMM_USD]
           ,[DAC_ASST_USD]
           ,[OTHR_EXPNS_USD]
           ,[PROV_COMM_USD]
           ,[SLDNG_SCL_COMM_USD]
           ,[OVR_COMM_USD]
           ,[DEFRD_COMM_USD]
           ,[PROFIT_COMM_PAID_USD]
           ,[NO_CLM_RBT_USD]
           ,[MATH_RESRV_USD]
           ,[ANUT_RESRV_USD]
           ,[LOB_TOT_USD]
           ,[FND_HELD_PREM_USD]
           ,[FND_HELP_LOSS_USD]
           ,[FND_RLSD_PREM_USD]
           ,[FND_RLSD_LOSS_USD]
           ,[INTR_FND_GRSS_USD]
           ,[INTR_FND_NET_USD]
           ,[TAX_REFUND_USD]
           ,[TAX_NON_REFUND_USD]
           ,[DEFRD_WTHLD_USD]
           ,[DEFRD_RELSD_USD]
           ,[PREM_PORT_IN_USD]
           ,[PREM_PORT_OUT_USD]
           ,[LOSS_PORT_IN_USD]
           ,[LOSS_PORT_OUT_USD]
           ,[COM_ACCT_LOSS_REFUND_USD]
           ,[EXCH_DIFF_USD]
           ,[ZRCH_IBNR_USD]
           ,[ZRCH_CONTG_FND_USD]
           ,[LAE_USD]
           ,[LOSS_PAID_USD]
           ,[LOSS_EXP_PAID_USD]
           ,[OS_LOSS_USD]
           ,[OS_LOSS_EXP_USD]
           ,[RPRT_IBNR_USD]
           ,[PREM_TAX_USD]
           ,[UNERND_PREM_USD]
           ,[ULT_PREM_USD]
           ,[BEG_IBNR_USD]
           ,[END_IBNR_USD]
           ,[EARNED_PREM_USD]
           ,[STLMT_BAL_USD]
           ,[REV_CD]
           ,LOB_NAME
           ,[SECTION_STATUS]
           ,[PREMIUM_TYPE]
           ,[concatenated_audit_string]
           ,[hash_byte_audit_number]
           ,[audit_number]
           ,[edw_audit_number]
           ,[source_key]
           
           )
           SELECT
            [DOC_NBR]
           ,[INV_NBR]
           ,[CNTRCT_NBR]
           ,[CNTRCT_NBR_ASSUMED]
           ,[CNTRCT_NBR_CEDED]
           ,[ORG_CURR_CD]
           ,[STLMT_CURR_CD]
           ,[DOC_TYP_CD]
           ,[CRTD_USR_ID]
           ,[PERM_USR_ID]
           ,[LAST_MOD_USR_ID]
           ,CAST(NET_BAL_AMT_ORIG AS varchar(50))
           ,CAST(NET_BAL_AMT_USD AS varchar(50))
           ,CAST(UNPD_AMT_ORIG AS varchar(50))
           ,CAST(UNPD_AMT_USD AS varchar(50))
           ,CAST(STLMT_BAL AS varchar(50))
           ,CAST(WRTN_PREM AS varchar(50))
           ,CAST(BRKRG AS varchar(50))
           ,CAST(COM_TOT AS varchar(50))
           ,CAST(CASH_LOSS_ADV_AMT AS varchar(50))
           ,CAST(CASH_LOSS_REFUND AS varchar(50))
           ,CAST(COMM AS varchar(50))
           ,CAST(DAC_ASST AS varchar(50))
           ,CAST(OTHR_EXPNS AS varchar(50))
           ,CAST(PROV_COMM AS varchar(50))
           ,CAST(SLDNG_SCL_COMM AS varchar(50))
           ,CAST(OVR_COMM AS varchar(50))
           ,CAST(DEFRD_COMM AS varchar(50))
           ,CAST(PROFIT_COMM_PAID AS varchar(50))
           ,CAST(NO_CLM_RBT AS varchar(50))
           ,CAST(MATH_RESRV AS varchar(50))
           ,CAST(ANUT_RESRV AS varchar(50))
           ,CAST(LOB_TOT AS varchar(50))
           ,CAST(FND_HELD_PREM AS varchar(50))
           ,CAST(FND_HELP_LOSS AS varchar(50))
           ,CAST(FND_RLSD_PREM AS varchar(50))
           ,CAST(FND_RLSD_LOSS AS varchar(50))
           ,CAST(INTR_FND_GRSS AS varchar(50))
           ,CAST(INTR_FND_NET AS varchar(50))
           ,CAST(TAX_REFUND AS varchar(50))
           ,CAST(TAX_NON_REFUND AS varchar(50))
           ,CAST(DEFRD_WTHLD AS varchar(50))
           ,CAST(DEFRD_RELSD AS varchar(50))
           ,CAST(PREM_PORT_IN AS varchar(50))
           ,CAST(PREM_PORT_OUT AS varchar(50))
           ,CAST(LOSS_PORT_IN AS varchar(50))
           ,CAST(LOSS_PORT_OUT AS varchar(50))
           ,CAST(COM_ACCT_LOSS_REFUND AS varchar(50))
           ,CAST(EXCH_DIFF AS varchar(50))
           ,CAST(ZRCH_IBNR AS varchar(50))
           ,CAST(ZRCH_CONTG_FND AS varchar(50))
           ,CAST(LAE AS varchar(50))
           ,CAST(LOSS_PAID AS varchar(50))
           ,CAST(LOSS_EXP_PAID AS varchar(50))
           ,CAST(OS_LOSS AS varchar(50))
           ,CAST(OS_LOSS_EXP AS varchar(50))
           ,CAST(RPRT_IBNR AS varchar(50))
           ,CAST(PREM_TAX AS varchar(50))
           ,CAST(UNERND_PREM AS varchar(50))
           ,[REGT_DT]
           ,[ACCNT_FRM_DT]
           ,[ACCNT_TO_DT]
           ,[DUE_DT]
           ,[RECV_DT]
           ,[CRTD_DT]
           ,[PERM_DT]
           ,[LAST_MOD_DT]
           ,[BYLINE_KEY]
           ,CAST(EARNED_PREM AS varchar(50))
           ,CAST(ULT_PREM AS varchar(50))
           ,CAST(BEG_IBNR AS varchar(50))
           ,CAST(END_IBNR AS varchar(50))
           ,CAST(WRTN_PREM_USD AS varchar(50))
           ,CAST(BRKRG_USD AS varchar(50))
           ,CAST(COM_TOT_USD AS varchar(50))
           ,CAST(CASH_LOSS_ADV_AMT_USD AS varchar(50))
           ,CAST(CASH_LOSS_REFUND_USD AS varchar(50))
           ,CAST(COMM_USD AS varchar(50))
           ,CAST(DAC_ASST_USD AS varchar(50))
           ,CAST(OTHR_EXPNS_USD AS varchar(50))
           ,CAST(PROV_COMM_USD AS varchar(50))
           ,CAST(SLDNG_SCL_COMM_USD AS varchar(50))
           ,CAST(OVR_COMM_USD AS varchar(50))
           ,CAST(DEFRD_COMM_USD AS varchar(50))
           ,CAST(PROFIT_COMM_PAID_USD AS varchar(50))
           ,CAST(NO_CLM_RBT_USD AS varchar(50))
           ,CAST(MATH_RESRV_USD AS varchar(50))
           ,CAST(ANUT_RESRV_USD AS varchar(50))
           ,CAST(LOB_TOT_USD AS varchar(50))
           ,CAST(FND_HELD_PREM_USD AS varchar(50))
           ,CAST(FND_HELP_LOSS_USD AS varchar(50))
           ,CAST(FND_RLSD_PREM_USD AS varchar(50))
           ,CAST(FND_RLSD_LOSS_USD AS varchar(50))
           ,CAST(INTR_FND_GRSS_USD AS varchar(50))
           ,CAST(INTR_FND_NET_USD AS varchar(50))
           ,CAST(TAX_REFUND_USD AS varchar(50))
           ,CAST(TAX_NON_REFUND_USD AS varchar(50))
           ,CAST(DEFRD_WTHLD_USD AS varchar(50))
           ,CAST(DEFRD_RELSD_USD AS varchar(50))
           ,CAST(PREM_PORT_IN_USD AS varchar(50))
           ,CAST(PREM_PORT_OUT_USD AS varchar(50))
           ,CAST(LOSS_PORT_IN_USD AS varchar(50))
           ,CAST(LOSS_PORT_OUT_USD AS varchar(50))
           ,CAST(COM_ACCT_LOSS_REFUND_USD AS varchar(50))
           ,CAST(EXCH_DIFF_USD AS varchar(50))
           ,CAST(ZRCH_IBNR_USD AS varchar(50))
           ,CAST(ZRCH_CONTG_FND_USD AS varchar(50))
           ,CAST(LAE_USD AS varchar(50))
           ,CAST(LOSS_PAID_USD AS varchar(50))
           ,CAST(LOSS_EXP_PAID_USD AS varchar(50))
           ,CAST(OS_LOSS_USD AS varchar(50))
           ,CAST(OS_LOSS_EXP_USD AS varchar(50))
           ,CAST(RPRT_IBNR_USD AS varchar(50))
           ,CAST(PREM_TAX_USD AS varchar(50))
           ,CAST(UNERND_PREM_USD AS varchar(50))
           ,CAST(ULT_PREM_USD AS varchar(50))
           ,CAST(BEG_IBNR_USD AS varchar(50))
           ,CAST(END_IBNR_USD AS varchar(50))
           ,CAST(EARNED_PREM_USD AS varchar(50))
           ,CAST(STLMT_BAL_USD AS varchar(50))
           ,[REV_CD]
           ,LOB_NAME
           ,[SECTION_STATUS]
           ,[PREMIUM_TYPE]

    ,NULL AS concatenated_audit_string,
    NULL AS hash_byte_audit_number,
    NULL AS audit_number,
    NULL AS edw_audit_number,
    4 AS source_key

    FROM #tds_ri_acct_summed
	
    -----------------------------------------------------------------------
	--- CEDED TRANSACTIONS SHOULD BE ZEROED OUT
	--- NEED TO CONFIRM THIS HAPPENS IN EDW1
	--- BUT THE AUDIT MATCHES PRODUCTION WHEN THIS IS DONE.
	-----------------------------------------------------------------------
	UPDATE EDW_Staging.tirs.tds_ri_acct
	SET NET_BAL_AMT_ORIG = 0.00
      , NET_BAL_AMT_USD = 0.00
      , UNPD_AMT_ORIG = 0.00
      , UNPD_AMT_USD = 0.00
      , STLMT_BAL = 0.00
      , WRTN_PREM = 0.00
      , BRKRG = 0.00
      , COM_TOT = 0.00
      , CASH_LOSS_ADV_AMT = 0.00
      , CASH_LOSS_REFUND = 0.00
      , COMM = 0.00
      , DAC_ASST = 0.00
      , OTHR_EXPNS = 0.00
      , PROV_COMM = 0.00
      , SLDNG_SCL_COMM = 0.00
      , OVR_COMM = 0.00
      , DEFRD_COMM = 0.00
      , PROFIT_COMM_PAID = 0.00
      , NO_CLM_RBT = 0.00
      , MATH_RESRV = 0.00
      , ANUT_RESRV = 0.00
      , LOB_TOT = 0.00
      , FND_HELD_PREM = 0.00
      , FND_HELP_LOSS = 0.00
      , FND_RLSD_PREM = 0.00
      , FND_RLSD_LOSS = 0.00
      , INTR_FND_GRSS = 0.00
      , INTR_FND_NET = 0.00
      , TAX_REFUND = 0.00
      , TAX_NON_REFUND = 0.00
      , DEFRD_WTHLD = 0.00
      , DEFRD_RELSD = 0.00
      , PREM_PORT_IN = 0.00
      , PREM_PORT_OUT = 0.00
      , LOSS_PORT_IN = 0.00
      , LOSS_PORT_OUT = 0.00
      , COM_ACCT_LOSS_REFUND = 0.00
      , EXCH_DIFF = 0.00
      , ZRCH_IBNR = 0.00
      , ZRCH_CONTG_FND = 0.00
      , LAE = 0.00
      , LOSS_PAID = 0.00
      , LOSS_EXP_PAID = 0.00
      , OS_LOSS = 0.00
      , OS_LOSS_EXP = 0.00
      , RPRT_IBNR = 0.00
      , PREM_TAX = 0.00
      , UNERND_PREM = 0.00
      , EARNED_PREM = 0.00
      , ULT_PREM = 0.00
      , BEG_IBNR = 0.00
      , END_IBNR = 0.00
      , WRTN_PREM_USD = 0.00
      , BRKRG_USD = 0.00
      , COM_TOT_USD = 0.00
      , CASH_LOSS_ADV_AMT_USD = 0.00
      , CASH_LOSS_REFUND_USD = 0.00
      , COMM_USD = 0.00
      , DAC_ASST_USD = 0.00
      , OTHR_EXPNS_USD = 0.00
      , PROV_COMM_USD = 0.00
      , SLDNG_SCL_COMM_USD = 0.00
      , OVR_COMM_USD = 0.00
      , DEFRD_COMM_USD = 0.00
      , PROFIT_COMM_PAID_USD = 0.00
      , NO_CLM_RBT_USD = 0.00
      , MATH_RESRV_USD = 0.00
      , ANUT_RESRV_USD = 0.00
      , LOB_TOT_USD = 0.00
      , FND_HELD_PREM_USD = 0.00
      , FND_HELP_LOSS_USD = 0.00
      , FND_RLSD_PREM_USD = 0.00
      , FND_RLSD_LOSS_USD = 0.00
      , INTR_FND_GRSS_USD = 0.00
      , INTR_FND_NET_USD = 0.00
      , TAX_REFUND_USD = 0.00
      , TAX_NON_REFUND_USD = 0.00
      , DEFRD_WTHLD_USD = 0.00
      , DEFRD_RELSD_USD = 0.00
      , PREM_PORT_IN_USD = 0.00
      , PREM_PORT_OUT_USD = 0.00
      , LOSS_PORT_IN_USD = 0.00
      , LOSS_PORT_OUT_USD = 0.00
      , COM_ACCT_LOSS_REFUND_USD = 0.00
      , EXCH_DIFF_USD = 0.00
      , ZRCH_IBNR_USD = 0.00
      , ZRCH_CONTG_FND_USD = 0.00
      , LAE_USD = 0.00
      , LOSS_PAID_USD = 0.00
      , LOSS_EXP_PAID_USD = 0.00
      , OS_LOSS_USD = 0.00
      , OS_LOSS_EXP_USD = 0.00
      , RPRT_IBNR_USD = 0.00
      , PREM_TAX_USD = 0.00
      , UNERND_PREM_USD = 0.00
      , ULT_PREM_USD = 0.00
      , BEG_IBNR_USD = 0.00
      , END_IBNR_USD = 0.00
      , EARNED_PREM_USD = 0.00
      , STLMT_BAL_USD = 0.00
	--select * from EDW_Staging.tirs.tds_ri_acct
	WHERE 1 = 1
	--AND CNTRCT_NBR IN ('136472023', '147902023', '185412023', '185422023', '185432023')
	AND CNTRCT_NBR_CEDED IS NOT NULL

	/*
	--or don't load ceded transactions at all?
	DELETE EDW_Staging.tirs.tds_ri_acct
	WHERE 1 = 1
	--AND CNTRCT_NBR IN ('136472023', '147902023', '185412023', '185422023', '185432023')
	AND CNTRCT_NBR_CEDED IS NOT NULL
	*/

	-- updates from [SSIS].[usp_TIRS_PostCleanup] which is being deactivated
	UPDATE tirs.tds_ri_acct
	SET DUE_DT = '2020M06D15'
	WHERE DUE_DT = '2050M06D15';

	UPDATE tirs.tds_ri_acct
	SET DUE_DT = '2004M07D01'
	WHERE DUE_DT = '0120M07D01';

	UPDATE tirs.tds_ri_acct
	SET DUE_DT = '2009M09D01',
		ACCNT_TO_DT = '2009M09D01'
	WHERE DOC_NBR IN ( '95482', '95930', '95931' );
	-- end updates from [SSIS].[usp_TIRS_PostCleanup]


    /*-------------------------------------------------------------------*/
	-- select top 10 * from EDW_Staging.tirs.tds_ri_acct
    UPDATE EDW_Staging.tirs.tds_ri_acct
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(
                                                             doc_nbr,
															 cntrct_nbr,
															 byline_key
                                                         )
                                               ) AS VARCHAR(32)),
        concatenated_audit_string = CONCAT(
                                              doc_nbr,
                                              '_',
                                              cntrct_nbr,
                                              '_',
                                              byline_key
                                          )
										  /*,
        TRANSACTION_REFERENCE = CONCAT(
                                              CLM_CD,
                                              '_',
                                              CLM_TXN_CD,
                                              '_',
                                              CNTRCT_SEC_NBR
                                          )*/
	WHERE 1=1

    --SELECT * FROM EDW_Staging.tirs.tds_ri_acct

    --TEMP/DEBUG CODE - try to exclude transactions we have already loaded from TIRS
    --DELETE FROM EDW_STAGING.tirs.tds_ri_acct
    --WHERE CNTRCT_NBR NOT IN (SELECT CONTRACT_NBR FROM EDW_STAGING.tirs.contract)

    --rowcount for etl_controller record
    SELECT @vn_rows_processed = COUNT(*) FROM EDW_STAGING.tirs.tds_ri_acct

    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;
