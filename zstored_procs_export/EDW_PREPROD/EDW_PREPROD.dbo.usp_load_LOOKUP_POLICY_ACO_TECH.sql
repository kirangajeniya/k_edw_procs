-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_ACO_TECH


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_ACO_TECH
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_ACO_TECH
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_ACO_TECH.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
 
	****************************************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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


	-- LOOKUP_DRAGON_POLICY_TECH
	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ACO_TECH];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ACO_TECH]
	(
			   [PLCY_NBR]
			   , [SUBID]
			   , [DRAGON_OBJECT_ID]
			   , [USER_SESSION_ID]
			   , [TRANSACTION_ID]
			   , [TIMESTAMP]
			   , [IT_CONSULTING]
			   , [PRE_PACK_SOFT]
			   , [TRAIN_ED_SERV]
			   , [OTHER_GR_A]
			   , [CUSTOM_SOFT]
			   , [ASP]
			   , [WEB_HOST]
			   , [BUSIN_PROCESS_SP]
			   , [E_COMM_RETAIL]
			   , [DBASE_MARKETING]
			   , [ONLINE_MEDIA]
			   , [OTHER_GR_B]
			   , [HOST_BUSINESS_APP]
			   , [ISP]
			   , [SECUR_SOFTWARE]
			   , [OTHER_GR_C]
			   , [FINAN_SERVICES]
			   , [MED_CLAIM_DIAGN_SCREEN]
			   , [FULL_SERV_ENTERP_OUTSOUR]
			   , [WEB_2]
			   , [OTHER_GR_D]
			   , [MATERIAL_EVENT_RETEN]
			   , [NETWORK_EXTOR_RETEN]
			   , [PRIVACY_WRONG_ACT_RETEN]
			   , [MEM_LIAB_COV_REQ]
			   , [BUS_INTER_COV_REQ]
			   , [CRISIS_MANAG_COV_REQ]
			   , [DATA_FOR_EXP_COV_REQ]
			   , [MEDIA_W_ACT_COV_REQ]
			   , [NET_SEC_ACT_COV_REQ]
			   , [NET_EXTOR_COV_REQ]
			   , [NOTIF_CR_MON_COV_REQ]
			   , [PRIV_W_ACT_COV_REQ]
			   , [F_PARTY_BIZ_INTER_PREM]
			   , [NETW_SECUIR_PREM]
			   , [NET_SEC_COV_SUBLIM]
			   , [PRIVACY_PREM]
			   , [PRIVACY_COV_SUBLIM]
			   , [MEDIA_PREM]
			   , [MEDIA_COV_SUBLIM]
			   , [ALL_INSUR_AGGR_LIMIT]
			   , [WRONG_ACT_RETEN]
			   , [NETW_EXTOR_LIMIT]
			   , [NOT_CR_MONIT_LIMIT]
			   , [BIZ_INRERR_AGGR_LIMIT]
			   , [F_PARTY_BI_BUSIN_LIM]
			   , [F_PARTY_BI_FORENS_LIM]
			   , [F_PARTY_BI_COSTS_LIM]
			   , [F_PARTY_BI_EXTRA_LIM]
			   , [CRISIS_MANAG_LIMIT]
			   , [DATA_FOR_EXPEN_LIMIT]
			   , [DATA_FOR_RETEN]
			   , [FIRST_PARTY_RETEN]
			   , [ACO_MEM_LIAB_LIMIT]
			   , [AVERAGE_EO_CLASS]
			   , [TOTAL_REVENUES]
			   , [RELATIVE_EXPOSURE_NETWORK]
			   , [RECORDS]
			   , [RELATIVE_EXPOSURE_MEDIA]
			   , [RETENTION_FIRST_PARTY_HOURS]
			   , [FIRST_PARTY_PCT]
		)
	SELECT
		 att_plcy.PLCY_NBR as PLCY_NBR 
		  , st.[SUBID]
		  , st.[DRAGON_OBJECT_ID]
		  , st.[USER_SESSION_ID]
		  , st.[TRANSACTION_ID]
		  , st.[TIMESTAMP]
		  , st.[IT_CONSULTING]
		  , st.[PRE_PACK_SOFT]
		  , st.[TRAIN_ED_SERV]
		  , st.[OTHER_GR_A]
		  , st.[CUSTOM_SOFT]
		  , st.[ASP]
		  , st.[WEB_HOST]
		  , st.[BUSIN_PROCESS_SP]
		  , st.[E_COMM_RETAIL]
		  , st.[DBASE_MARKETING]
		  , st.[ONLINE_MEDIA]
		  , st.[OTHER_GR_B]
		  , st.[HOST_BUSINESS_APP]
		  , st.[ISP]
		  , st.[SECUR_SOFTWARE]
		  , st.[OTHER_GR_C]
		  , st.[FINAN_SERVICES]
		  , st.[MED_CLAIM_DIAGN_SCREEN]
		  , st.[FULL_SERV_ENTERP_OUTSOUR]
		  , st.[WEB_2]
		  , st.[OTHER_GR_D]
		  , st.[MATERIAL_EVENT_RETEN]
		  , st.[NETWORK_EXTOR_RETEN]
		  , st.[PRIVACY_WRONG_ACT_RETEN]
		  , st.[MEM_LIAB_COV_REQ]
		  , st.[BUS_INTER_COV_REQ]
		  , st.[CRISIS_MANAG_COV_REQ]
		  , st.[DATA_FOR_EXP_COV_REQ]
		  , st.[MEDIA_W_ACT_COV_REQ]
		  , st.[NET_SEC_ACT_COV_REQ]
		  , st.[NET_EXTOR_COV_REQ]
		  , st.[NOTIF_CR_MON_COV_REQ]
		  , st.[PRIV_W_ACT_COV_REQ]
		  , st.[F_PARTY_BIZ_INTER_PREM]
		  , st.[NETW_SECUIR_PREM]
		  , st.[NET_SEC_COV_SUBLIM]
		  , st.[PRIVACY_PREM]
		  , st.[PRIVACY_COV_SUBLIM]
		  , st.[MEDIA_PREM]
		  , st.[MEDIA_COV_SUBLIM]
		  , st.[ALL_INSUR_AGGR_LIMIT]
		  , st.[WRONG_ACT_RETEN]
		  , st.[NETW_EXTOR_LIMIT]
		  , st.[NOT_CR_MONIT_LIMIT]
		  , st.[BIZ_INRERR_AGGR_LIMIT]
		  , st.[F_PARTY_BI_BUSIN_LIM]
		  , st.[F_PARTY_BI_FORENS_LIM]
		  , st.[F_PARTY_BI_COSTS_LIM]
		  , st.[F_PARTY_BI_EXTRA_LIM]
		  , st.[CRISIS_MANAG_LIMIT]
		  , st.[DATA_FOR_EXPEN_LIMIT]
		  , st.[DATA_FOR_RETEN]
		  , st.[FIRST_PARTY_RETEN]
		  , st.[ACO_MEM_LIAB_LIMIT]
		  , st.[AVERAGE_EO_CLASS]
		  , st.[TOTAL_REVENUES]
		  , st.[RELATIVE_EXPOSURE_NETWORK]
		  , st.[RECORDS]
		  , st.[RELATIVE_EXPOSURE_MEDIA]
		  , st.[RETENTION_FIRST_PARTY_HOURS]
		  , st.[FIRST_PARTY_PCT]
  	FROM [AW_SRC].[darwin].[DW_POLICY_ACO_TECH] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
					AND att_plcy.END_DATE = '12/31/9999'
			WHERE   st.transaction_id = ( SELECT     MAX(ISNULL(y.transaction_id, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_ACO_TECH] y
							WHERE st.SUBID = y.SUBID
				)
				AND att_plcy.PLCY_NBR IS NOT NULL
                        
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

