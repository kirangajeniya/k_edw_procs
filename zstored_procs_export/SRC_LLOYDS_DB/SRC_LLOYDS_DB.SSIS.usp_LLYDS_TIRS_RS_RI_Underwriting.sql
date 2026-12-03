-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TIRS_RS_RI_Underwriting



CREATE PROCEDURE [SSIS].[usp_LLYDS_TIRS_RS_RI_Underwriting]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_TIRS_RS_RI_Underwriting
* Parameters: None
*			
*  
* Purpose:	Adds Lloyds specific columns to usp_LLYDS_TIRS_RS_RI_Underwriting





*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:
* Simon Assender		22 Oct 2012		Added in dAWCombinedRatio
*********************************************************************************************************/


SET NOCOUNT ON

DECLARE @vsPrintMessage NVARCHAR(2000)='',@vsSQL AS NVARCHAR(MAX)

    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY

BEGIN TRANSACTION

SET @vsPrintMessage =  'Delete Lloyds records'


DELETE FROM EDW_PREPROD.whsusr.RS_RI_UNDERWRITING
WHERE CNTRCT_SEC_OID IN

(

	SELECT mp.CNTRCT_SEC 
	FROM EDW_PREPROD.dbo.MAP_CONTRACT mp
	JOIN EDW_PREPROD.dbo.ATT_CONTRACT c
	ON c.BE_ID=mp.CONTRACT
	WHERE c.PLCY_SRC='OPENBOX'
	AND mp.END_DATE='12/31/9999'

)



SET @vsPrintMessage =  'Add columns to EDW_PREPROD.whsusr.RS_RI_UNDERWRITING'



IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_EST_NET_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_EST_NET_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_EST_NET_PREM_USD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_EST_NET_PREM_USD DECIMAL(22,2) DEFAULT 0.00 NOT NULL

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='EST_NET_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD EST_NET_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='EST_NET_PREM_USD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD EST_NET_PREM_USD DECIMAL(22,2) DEFAULT 0.00 NOT NULL


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='REV_CD_CD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD REV_CD_CD VARCHAR(200)


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='REV_CD_DESC')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD REV_CD_DESC VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='REV_CD_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD REV_CD_PCT NUMERIC(5,2) DEFAULT 0.00 NOT NULL ---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='WRTN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD WRTN_LN_PCT NUMERIC(5,2) DEFAULT 0.00 NOT NULL ---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='EST_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD EST_LN_PCT NUMERIC(5,2) DEFAULT 0.00 NOT NULL ---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AUDIT_NBR')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AUDIT_NBR NUMERIC(20,0) DEFAULT 0 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='ORIG_EXCHANGE_RATE')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD ORIG_EXCHANGE_RATE DECIMAL(22,9) DEFAULT 0.00 NOT NULL---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CURR_EXCHANGE_RATE')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CURR_EXCHANGE_RATE DECIMAL(22,9) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_BRKRG_FEE')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_BRKRG_FEE DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_BRKRG_FEE_USD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_BRKRG_FEE_USD DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_DPST_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_DPST_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_DPST_PREM_USD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_DPST_PREM_USD DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_FLAT_MIN_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_FLAT_MIN_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='AWAC_FLAT_MIN_PREM_USD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD AWAC_FLAT_MIN_PREM_USD DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage

---CNTRCT LEVEl COLUMNS

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_PREM_CURR_CD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_PREM_CURR_CD VARCHAR(200)---this is the deduction percentage


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_EST_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_EST_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_EST_NET_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_EST_NET_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_AWAC_EST_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_AWAC_EST_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_AWAC_EST_NET_PREM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_AWAC_EST_NET_PREM DECIMAL(22,2) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_EXCHANGE_RATE')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_EXCHANGE_RATE DECIMAL(22,9) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_AWAC_BRKRG_FEE')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_AWAC_BRKRG_FEE DECIMAL(22,9) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='CNTRCT_BRKRG_FEE')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD CNTRCT_BRKRG_FEE DECIMAL(22,9) DEFAULT 0.00 NOT NULL---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='EXPOS_CNTRY_CD')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD EXPOS_CNTRY_CD VARCHAR(20)---this is the deduction percentage

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='EXPOS_CNTRY_NM')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD EXPOS_CNTRY_NM VARCHAR(200)---this is the deduction percentage

---add signed line%

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='SGN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD SGN_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the signing percentage that comes in

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='ACTL_SGN_LN_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD ACTL_SGN_LN_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the signing percentage that comes in

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='ACTL_SGN_ORDER_PCT')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD ACTL_SGN_ORDER_PCT NUMERIC(18,8) DEFAULT 0.00 NOT NULL ---this is the signing percentage that comes in

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.whsusr.RS_RI_UNDERWRITING') and name='COMBINED_RATIO')
ALTER TABLE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING ADD COMBINED_RATIO NUMERIC(18,2) DEFAULT 0.00 NULL 

SET @vsPrintMessage =  'Update Columns'


SET @vsSQL='

UPDATE EDW_PREPROD.whsusr.RS_RI_UNDERWRITING
SET REV_CD_DESC=''Premium''

'
EXEC (@vsSQL)

--PRINT @vsSQL


/**********************************

Populate WHSUSR.RS_RI_UNDERWRITING
**********************************/




SET @vsPrintMessage =  'Populate WHSUSR.RS_RI_UNDERWRITING'



SET @vsSQL='

INSERT INTO EDW_PREPROD.WHSUSR.RS_RI_UNDERWRITING
(

CNTRCT_SEC_OID
,TIRS_ADJ_DT_FROM_DAY_OID
,TIRS_ADJ_DT_TO_DAY_OID
,TIRS_ORIG_TIRS_ORIG_CURR_
,TRANSACTION_DATE
,TRANSACTION_REFERENCE
,AWAC_EST_PREM
,BRKRG_FEE
,AWAC_BRKRG_FEE
,DPST_PREM
,INIT_EST_PREM
,EST_PREM
,FLAT_MIN_PREM
,SUBJ_PREM
,AWAC_EST_PREM_USD
,BRKRG_FEE_USD
,AWAC_BRKRG_FEE_USD
,DPST_PREM_USD
,EST_PREM_USD
,FLAT_MIN_PREM_USD
,INIT_EST_PREM_USD
,SUBJ_PREM_USD
,AWAC_EST_NET_PREM
,AWAC_EST_NET_PREM_USD
,EST_NET_PREM
,EST_NET_PREM_USD
,REV_CD_CD
,REV_CD_DESC
,REV_CD_PCT
,WRTN_LN_PCT
,EST_LN_PCT
,AUDIT_NBR
,ORIG_EXCHANGE_RATE
,CURR_EXCHANGE_RATE
,AWAC_DPST_PREM
,AWAC_DPST_PREM_USD
,AWAC_FLAT_MIN_PREM
,AWAC_FLAT_MIN_PREM_USD
,CNTRCT_PREM_CURR_CD
,CNTRCT_EST_PREM
,CNTRCT_EST_NET_PREM
,CNTRCT_AWAC_EST_PREM
,CNTRCT_AWAC_EST_NET_PREM
,CNTRCT_EXCHANGE_RATE
,CNTRCT_BRKRG_FEE
,CNTRCT_AWAC_BRKRG_FEE
,EXPOS_CNTRY_CD
,EXPOS_CNTRY_NM
,SGN_LN_PCT
,ACTL_SGN_LN_PCT
,ACTL_SGN_ORDER_PCT	

,COMBINED_RATIO
)


SELECT
ATT_CNTRCT.BE_ID AS CNTRCT_SEC_OID
,TIRS_ADJ_DT_FROM.BE_ID AS TIRS_ADJ_DT_FROM_DAY_OID
,TIRS_ADJ_DT_TO.BE_ID AS TIRS_ADJ_DT_TO_DAY_OID
,ATT_TIRS_ORIG_CURR.BE_ID AS TIRS_ORIG_TIRS_ORIG_CURR_
,GETDATE() AS TRANSACTION_DATE
,TDS.AUDIT_NBR AS TRANSACTION_REFERENCE
,TDS.AWAC_EST_PREM
,TDS.BRKRG_FEE
,TDS.AWAC_BRKRG_FEE
,TDS.DPST_PREM
,TDS.INIT_EST_PREM
,TDS.EST_PREM
,TDS.FLAT_MIN_PREM
,TDS.SUBJ_PREM
,TDS.AWAC_EST_PREM_USD
,TDS.BRKRG_FEE_USD
,TDS.AWAC_BRKRG_FEE_USD
,TDS.DPST_PREM_USD
,TDS.EST_PREM_USD
,TDS.FLAT_MIN_PREM_USD
,TDS.INIT_EST_PREM_USD
,TDS.SUBJ_PREM_USD
,TDS.AWAC_EST_NET_PREM
,TDS.AWAC_EST_NET_PREM_USD
,TDS.EST_NET_PREM
,TDS.EST_NET_PREM_USD
,TDS.REV_CD_CD
,TDS.REV_CD_DESC
,TDS.REV_CD_PCT
,TDS.WRTN_LN_PCT
,TDS.EST_LN_PCT
,TDS.AUDIT_NBR
,TDS.ORIG_EXCHANGE_RATE
,TDS.CURR_EXCHANGE_RATE
,TDS.AWAC_DPST_PREM
,TDS.AWAC_DPST_PREM_USD
,TDS.AWAC_FLAT_MIN_PREM
,TDS.AWAC_FLAT_MIN_PREM_USD
,TDS.CNTRCT_PREM_CURR_CD
,TDS.CNTRCT_EST_PREM
,TDS.CNTRCT_EST_NET_PREM
,TDS.CNTRCT_AWAC_EST_PREM
,TDS.CNTRCT_AWAC_EST_NET_PREM
,TDS.CNTRCT_EXCHANGE_RATE
,TDS.CNTRCT_BRKRG_FEE
,TDS.CNTRCT_AWAC_BRKRG_FEE
,TDS.EXPOS_CNTRY_CD
,TDS.EXPOS_CNTRY_NM
,TDS.SGN_LN_PCT
,TDS.ACTL_SGN_LN_PCT
,TDS.ACTL_SGN_ORDER_PCT	

,PS.dAWCombinedRatio

--select COUNT(1)
FROM EDW_Staging.dbo.TIRS_STG_TDS_Contract_LLYDS TDS
JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC ATT_CNTRCT
ON TDS.CNTRCT_SEC_NBR COLLATE database_default=ATT_CNTRCT.CNTRCT_SEC_NBR AND ATT_CNTRCT.END_DATE=''12/31/9999''
JOIN EDW_PREPROD.dbo.map_time TIRS_ADJ_DT_FROM 
ON TDS.ADJ_DT_FROM COLLATE database_default = TIRS_ADJ_DT_FROM.DAY_CODE 
JOIN EDW_PREPROD.dbo.map_time TIRS_ADJ_DT_TO 
ON TDS.ADJ_DT_TO COLLATE database_default = TIRS_ADJ_DT_TO.DAY_CODE 
JOIN EDW_PREPROD.dbo.ATT_TIRS_ORIG_CURR ATT_TIRS_ORIG_CURR
ON TDS.PREM_CURR_CD COLLATE database_default=ATT_TIRS_ORIG_CURR.TIRS_ORIG_CURR_CD AND ATT_TIRS_ORIG_CURR.END_DATE=''12/31/9999''
INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps
ON ps.lPolicySectionKey = TDS.lPolicySectionKey
'

EXEC (@vsSQL)
--PRINT @vsSQL

/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading LOOKUP_LLOYDS_OPENBOX from tbl_staging_lookup_lloyds_genius between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

SET NOCOUNT OFF

END

