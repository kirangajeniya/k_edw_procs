-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_Dashboard_Direct_Create_Reporting_Tables



CREATE PROCEDURE [SSIS].[usp_Dashboard_Direct_Create_Reporting_Tables]

AS /*****************************************************************************
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		10/19/09	rohit			convert from .sql
	**		12/11/12	rmm			convert to template
	**		13/08/29	tq			removed claims opened in error on dash_Direct_Claims_Final_NEW
	**		14/02/19	tq			added OB closed dates and handlers in dash_Direct_Claims_Final_NEW
	**		15/02/11	tq			performance tuning and removing unneccesary code
	**		01-Apr-16	tq			L Codes
			2018-04-16	gRAY			Update currency code logic to resolve Genius non ISO currency codes issue
        **              2021-02-12      BD                      Reference EDW2 claim user map table
        **              2021-06-30      BD                      Optimization
        **              2021-10-11      BD                      Refactor query
        **              2021-12-07      TP                      Refactor query for columns LVL1_CAT_NAME & LVL1_CAT_CD to eliminate the update after the insert of 4M+ rows
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

        CREATE TABLE #Dash_columnstore_helper (id int NOT NULL, INDEX c CLUSTERED COLUMNSTORE);
				
        TRUNCATE TABLE edw_staging.dbo.dash_Direct_Claims_Final_NEW

        INSERT [dbo].[dash_Direct_Claims_Final_NEW](
	[Reporting_Date],
	[ASSRD_NAME],
	[CLAIMANT_NAME],
	[PLCY_NBR],
	[BRANCH_NAME],
	[PLCY_PROD_DEPT_NAME],
	[PLCY_LOB_NAME],
	[CLM_MSTR_REF],
	[CLM_STAT_NAME],
	[DT_LOSS_FROM],
	[LOSS_CAUSE_NAME],
	[ACTN_CD],
	[SEVERITY_CODE],
	[LVL1_CAT_NAME],
	[LVL1_CAT_CD],
	[CLM_HNDLR_NAME],
	[CLM_NAME],
	[CLAIM_SOURCE],
	[CLM_PD_USD],
	[CLM_PD_RI_USD],
	[CLM_PD_NET_USD],
	[CLM_RES_USD],
	[CLM_RES_RI_USD],
	[CLM_RES_NET_USD],
	[PROD_CD],
	[PROD_NAME],
	[LOSS_CAUSE_CD],
	[LOSS_AREA_CD],
	[LOSS_AREA_NAME],
	[ADVSD_DT],
	[PAYEE_NAME],
	[CLM_USR_NAME],
	[CLM_CLOSED_DATE],
	[CLM_INCURRED],
	[CLM_IND_PD_USD],
	[CLM_EXP_PD_USD],
	[CLM_ALAE_PD_USD],
	[CLM_DEF_PD_USD],
	[CLM_LIT_PD_USD],
	[CLM_LEG_PD_USD],
	[CLM_SAL_PD_USD],
	[CLM_SUB_PD_USD],
	[CLM_IND_RES_USD],
	[CLM_EXP_RES_USD],
	[CLM_ALAE_RES_USD],
	[CLM_DEF_RES_USD],
	[CLM_LIT_RES_USD],
	[CLM_LEG_RES_USD],
	[CLM_SAL_RES_USD],
	[CLM_SUB_RES_USD],
	[CLM_IND_PD_RI_USD],
	[CLM_EXP_PD_RI_USD],
	[CLM_ALAE_PD_RI_USD],
	[CLM_DEF_PD_RI_USD],
	[CLM_LIT_PD_RI_USD],
	[CLM_LEG_PD_RI_USD],
	[CLM_SAL_PD_RI_USD],
	[CLM_SUB_PD_RI_USD],
	[CLM_IND_RES_RI_USD],
	[CLM_EXP_RES_RI_USD],
	[CLM_ALAE_RES_RI_USD],
	[CLM_DEF_RES_RI_USD],
	[CLM_LIT_RES_RI_USD],
	[CLM_LEG_RES_RI_USD],
	[CLM_SAL_RES_RI_USD],
	[CLM_SUB_RES_RI_USD],
	[DEF_DED_PD],
	[DEF_DED_RES],
	[DEF_DED_RECOVERED],
	[IND_DED_PD],
	[IND_DED_RES],
	[IND_DED_RECOVERED],
	[LAE_RECOVERED],
	[IND_OTHER_RECOVERED],
	[ATTACHMENT_DT],
	[ACTN_SEVERITY_CODE],
	[CLM_CREATOR],
	[CLM_MVMT_TYP2_CD],
	[BE_NAME],
	[MBU],
	[L01],
	[L02],
	[L03],
	[L06],
	[L10],
	[RPTCURR1_CD],
	[RPTCURR2_CD],
	[GD1])
SELECT
rs.accounting_period_date AS Reporting_Date,
pol.ASSRD_LEGAL_NM AS ASSRD_NAME ,
clm.CLAIMANT_NAME ,
pol.PLCY_NBR ,
pol.BRANCH_NAME ,
pol.PLCY_PROD_DEPT_NAME ,
pol.PLCY_LOB_NAME ,
clm.CLM_MSTR_REF ,
CASE WHEN clm.CLM_STAT_NAME = 'Closed' THEN 'Finalised'
ELSE clm.CLM_STAT_NAME
END AS CLM_STAT_NAME ,
clm.DT_LOSS_FROM ,
clm.LOSS_CAUSE_NAME ,
CAST(REPLACE(clm.ACTN_CD, 'CS', '') AS VARCHAR(255)) AS ACTN_CD ,
clm.SEVERITY_CODE ,
ISNULL(NULLIF(ISNULL(REPLACE(clm.LVL1_CAT_NAME + clm.LVL2_CAT_NAME + clm.LVL3_CAT_NAME, 'Uncoded', ''), 'Uncoded'), ''), 'Uncoded') AS LVL1_CAT_NAME ,
ISNULL(NULLIF(ISNULL(REPLACE(clm.LVL1_CAT_CD + clm.LVL2_CAT_CD+ clm.LVL3_CAT_CD, '-9999', ''), '-9999'), ''), '-9999') AS LVL1_CAT_CD ,
clm.CLM_HNDLR_NAME ,
clm.CLM_NAME ,
clm.CLAIM_SOURCE ,
-- mtr.K2PERIOD_OF_TIME AS Reporting_Date ,
ISNULL(SUM(rs.CLM_PD_USD), 0) AS CLM_PD_USD ,
ISNULL(SUM(rs.CLM_PD_RI_USD), 0) AS CLM_PD_RI_USD ,
ISNULL(SUM(rs.CLM_PD_USD), 0) + ISNULL(SUM(rs.CLM_PD_RI_USD), 0) AS CLM_PD_NET_USD ,
ISNULL(SUM(rs.clm_res_usd_GL_monthly),0) AS CLM_RES_USD ,
ISNULL(SUM(rs.clm_res_ri_usd_GL_monthly),0) AS CLM_RES_RI_USD ,
ISNULL(SUM(rs.clm_res_usd_GL_monthly), 0) + ISNULL(SUM(rs.clm_res_ri_usd_GL_monthly), 0) AS CLM_RES_NET_USD ,
pol.PROD_CD ,
pol.PROD_NAME ,
clm.LOSS_CAUSE_CD ,
clm.LOSS_AREA_CD ,
clm.LOSS_AREA_NAME ,
CLM.ADVSD_DT ,
-- mtt.K2PERIOD_OF_TIME AS TXN_DT ,
py.PAYEE_NAME ,
mcu.CLM_USR_NAME AS CLM_USR_NAME ,
-- etr.K2PERIOD_OF_TIME AS entry_DT ,
clm.CLAIM_CLOSED_DATE AS CLM_CLOSED_DATE ,
SUM(rs.CLM_PD_USD + rs.CLM_RES_USD) AS CLM_INCURRED ,
SUM(rs.CLM_IND_PD_USD) AS CLM_IND_PD_USD ,
SUM(rs.CLM_EXP_PD_USD) AS CLM_EXP_PD_USD ,
SUM(rs.CLM_ALAE_PD_USD) AS CLM_ALAE_PD_USD ,
SUM(rs.CLM_DEF_PD_USD) AS CLM_DEF_PD_USD ,
SUM(rs.CLM_LIT_PD_USD) AS CLM_LIT_PD_USD ,
SUM(rs.CLM_LEG_PD_USD) AS CLM_LEG_PD_USD ,
SUM(rs.CLM_SAL_PD_USD) AS CLM_SAL_PD_USD ,
SUM(rs.CLM_SUB_PD_USD) AS CLM_SUB_PD_USD ,
SUM(rs.CLM_IND_RES_USD) AS CLM_IND_RES_USD ,
SUM(rs.CLM_EXP_RES_USD) AS CLM_EXP_RES_USD ,
SUM(rs.CLM_ALAE_RES_USD) AS CLM_ALAE_RES_USD ,
SUM(rs.CLM_DEF_RES_USD) AS CLM_DEF_RES_USD ,
SUM(rs.CLM_LIT_RES_USD) AS CLM_LIT_RES_USD ,
SUM(rs.CLM_LEG_RES_USD) AS CLM_LEG_RES_USD ,
SUM(rs.CLM_SAL_RES_USD) AS CLM_SAL_RES_USD ,
SUM(rs.CLM_SUB_RES_USD) AS CLM_SUB_RES_USD ,
SUM(rs.CLM_IND_PD_RI_USD) AS CLM_IND_PD_RI_USD -- ceded paid amts
,
SUM(rs.CLM_exp_PD_RI_USD) AS CLM_EXP_PD_RI_USD ,
SUM(rs.CLM_alae_PD_RI_USD) AS CLM_ALAE_PD_RI_USD ,
SUM(rs.CLM_def_PD_RI_USD) AS CLM_DEF_PD_RI_USD ,
SUM(rs.CLM_lit_PD_RI_USD) AS CLM_LIT_PD_RI_USD ,
SUM(rs.CLM_leg_PD_RI_USD) AS CLM_LEG_PD_RI_USD ,
SUM(rs.CLM_sal_PD_RI_USD) AS CLM_SAL_PD_RI_USD ,
SUM(rs.CLM_sub_PD_RI_USD) AS CLM_SUB_PD_RI_USD ,
SUM(rs.CLM_IND_RES_RI_USD) AS CLM_IND_RES_RI_USD -- ceded res amts
,
SUM(rs.CLM_exp_RES_RI_USD) AS CLM_EXP_RES_RI_USD ,
SUM(rs.CLM_alae_RES_RI_USD) AS CLM_ALAE_RES_RI_USD ,
SUM(rs.CLM_def_RES_RI_USD) AS CLM_DEF_RES_RI_USD ,
SUM(rs.CLM_lit_RES_RI_USD) AS CLM_LIT_RES_RI_USD ,
SUM(rs.CLM_leg_RES_RI_USD) AS CLM_LEG_RES_RI_USD ,
SUM(rs.CLM_sal_RES_RI_USD) AS CLM_SAL_RES_RI_USD ,
SUM(rs.CLM_sub_RES_RI_USD) AS CLM_SUB_RES_RI_USD ,
SUM(rs.DEF_DED_PD) AS DEF_DED_PD -- ivos dedictibles
,
SUM(rs.DEF_DED_RES) AS DEF_DED_RES ,
SUM(rs.DEF_DED_RECOVERED) AS DEF_DED_RECOVERED ,
SUM(rs.IND_DED_PD) AS IND_DED_PD ,
SUM(rs.IND_DED_RES) AS IND_DED_RES ,
SUM(rs.IND_DED_RECOVERED) AS IND_DED_RECOVERED ,
SUM(rs.LAE_RECOVERED) AS LAE_RECOVERED ,
SUM(rs.IND_OTHER_RECOVERED) AS IND_OTHER_RECOVERED ,
CASE WHEN pauth.CLAIM_PAYMENT_AUTHORISER_ = 'DRW_BRDSPIRE_FEED'
THEN CLM.ADVSD_DT + 1
ELSE clm.ATTCH_DT
END AS ATTACHMENT_DT ,
CAST(CASE WHEN clm.CLAIM_SOURCE = 'IVOS' THEN clm.SEVERITY_CODE
ELSE REPLACE(clm.ACTN_CD, 'CS', '')
END AS VARCHAR(255)) AS ACTN_SEVERITY_CODE ,
cr.EntryUserName AS CLM_CREATOR ,
mt2.CLM_MVMT_TYP2_CD ,
mt2.BE_NAME ,
MBU = rs.MBU,
L01 = rs.L01,
L02 = rs.L02,
L03 = rs.L03,
L06 = rs.L06,
L10 = rs.L10,
RPTCURR1_CD = rs.RPTCURR1_CD,
RPTCURR2_CD = rs.RPTCURR2_CD,
GD1 = rs.GD1

FROM EDW_PREPROD.dbo.MAP_CLM_EDW clm
LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Claim rs ON clm.BE_ID = rs.CLM_SECT_OID
LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol ON pol.BE_ID = clm.MSTR_PLCY_PARENT
LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PAYEE py ON py.BE_ID = rs.PAYEE_OID
LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_CLAIM_USER_EDW mcu ON mcu.BE_ID = rs.CLM_USR_OID
AND mcu.END_DATE = '12/31/9999'
LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_CLAIM_PAYMENT_AUTHORI pauth ON rs.CLAIM_PAYMENT_AUTH_OID = pauth.BE_ID
AND pauth.END_DATE = '12/31/9999'
LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_CLAIM_CREATOR cr ON clm.CLM_MSTR_REF = cr.ClaimMasterRef
LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2_EDW mt2 ON mt2.BE_ID = rs.CLAIM_MVMT_TYPE_2_OID
AND mt2.END_DATE = '12/31/9999'
LEFT JOIN #Dash_columnstore_helper ON 1 = 0
WHERE clm_mstr_ref NOT IN ( 'Not classified at this level',
'-9999', 'C013955/001-005',
'C000625/007-109', 'C009172/002-013' )
AND ISNULL(rs.AMOUNT_RETAINED_FLAG_OID, '-9999') <> '28598841' -- not equal to retained
AND claimant_name <> 'Opened in Error'
-- AND ISNULL(mtr.K2PERIOD_OF_TIME,GETDATE()) >= '01/01/2007'
AND ISNULL(rs.accounting_period_date,GETDATE()) >= '2007-01-01'
AND clm.CLM_MSTR_REF NOT LIKE 'R%'
GROUP BY rs.accounting_period_date,
pol.ASSRD_LEGAL_NM ,
clm.CLAIMANT_NAME ,
pol.PLCY_NBR ,
pol.BRANCH_NAME ,
pol.PLCY_PROD_DEPT_NAME ,
pol.PLCY_LOB_NAME ,
clm.CLM_MSTR_REF ,
clm.CLM_STAT_NAME ,
clm.DT_LOSS_FROM ,
clm.LOSS_CAUSE_NAME ,
clm.ACTN_CD ,
clm.SEVERITY_CODE ,
clm.LVL1_CAT_NAME ,
clm.LVL2_CAT_NAME ,
clm.LVL3_CAT_NAME ,
clm.LVL1_CAT_CD ,
clm.LVL2_CAT_CD ,
clm.LVL3_CAT_CD ,
clm.CLM_HNDLR_NAME ,
clm.CLM_NAME ,
clm.CLAIM_SOURCE ,
-- mtr.K2PERIOD_OF_TIME ,
-- fx.ExchangeRate ,
pol.PROD_CD ,
pol.PROD_NAME ,
clm.LOSS_CAUSE_CD ,
clm.LOSS_AREA_CD ,
clm.LOSS_AREA_NAME ,
CLM.ADVSD_DT ,
-- mtt.K2PERIOD_OF_TIME ,
py.PAYEE_NAME ,
mcu.CLM_USR_NAME ,
-- etr.K2PERIOD_OF_TIME ,
clm.CLAIM_CLOSED_DATE ,
clm.ATTCH_DT ,
pauth.CLAIM_PAYMENT_AUTHORISER_ ,
cr.entryusername ,
mt2.CLM_MVMT_TYP2_CD ,
mt2.BE_NAME ,
rs.MBU,
rs.L01,
rs.L02,
rs.L03,
rs.L06,
rs.L10,
rs.RPTCURR1_CD,
rs.RPTCURR2_CD,
rs.GD1 


	-- OB handler and closed dates
        UPDATE  lkp
        SET     CLM_HNDLR_NAME = ob.HandlerName
        FROM    edw_staging.dbo.dash_Direct_Claims_Final_NEW lkp
                INNER JOIN ( SELECT DISTINCT
                                    clm.sClaimReference COLLATE Latin1_General_CI_AI CLM_MSTR_REF ,
                                    sNotes AS HandlerName
                             FROM   SRC_LLOYDS_DB.dbo.ClaimNotes cn
                                    INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfClaimNote tcn ON tcn.lTypeOfClaimNoteKey = cn.lTypeOfNoteKey
                                                              AND tcn.sCode = 'CH'
                                    INNER JOIN SRC_LLOYDS_DB.dbo.Claim clm ON clm.lClaimKey = cn.lClaimKey
                           ) ob ON ob.CLM_MSTR_REF = lkp.CLM_MSTR_REF
        WHERE   lkp.CLAIM_SOURCE = 'openbox'
		AND lkp.CLM_HNDLR_NAME <> ob.HandlerName COLLATE Latin1_General_CI_AI 
					 
        UPDATE  lkp
        SET     CLM_CLOSED_DATE = ob.CLM_CLOSED_DATE
        FROM    edw_staging.dbo.dash_Direct_Claims_Final_NEW lkp
                INNER JOIN ( SELECT cbl.lclaimkey ,
                                    CASE WHEN sBureauStatus = 'C'
                                         THEN 'Closed'
                                         ELSE 'Open'
                                    END sBureauStatus ,
                                    dtBureauClosed CLM_CLOSED_DATE ,
                                    clm.sClaimReference COLLATE Latin1_General_CI_AI CLM_MSTR_REF
                             FROM   SRC_LLOYDS_DB.dbo.ClaimBureauLloyds cbl
                                    INNER JOIN SRC_LLOYDS_DB.dbo.Claim clm ON clm.lClaimKey = cbl.lclaimkey
                           ) ob ON ob.CLM_MSTR_REF = lkp.CLM_MSTR_REF
        WHERE   lkp.CLAIM_SOURCE = 'openbox'
		AND lkp.CLM_CLOSED_DATE IS NULL
        AND ob.CLM_CLOSED_DATE IS NOT null
					  

						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH

