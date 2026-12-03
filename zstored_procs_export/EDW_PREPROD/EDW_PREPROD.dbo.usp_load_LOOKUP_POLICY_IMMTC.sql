-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IMMTC


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IMMTC
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_IMMTC
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IMMTC.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
	**		01/28/2019	Tom Pickrell	 add DOT_NUMBER & MC_NUMBER fields
 
*************************************************************************************************************/
	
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


-- LOOKUP_DRAGON_POLICY_IMMTC

	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMMTC];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMMTC]
           ([PLCY_NBR]
           ,[SUBID]
           ,[DRAGON_OBJECT_ID]
           ,[USER_SESSION_ID]
           ,[TRANSACTION_ID]
           ,[TIMESTAMP]
           ,[IM7455]
           ,[IM7456]
           ,[IM7469]
           ,[IM7472]
           ,[IM7486]
           ,[RF_PER_VEHICLE]
           ,[RF_NUM_VEHICLES]
           ,[RF_NUM_REF_VEHICLES]
           ,[RF_COMMODITY_CLASSIFICATION]
           ,[RF_COMMODITY_CLASS_INDEX]
           ,[RF_ANNUAL_GROSS_RECEIPTS]
           ,[RF_LOSS_COST]
           ,[RF_COMPANY_LOSS_COST]
           ,[RF_BASIC_LOAD]
           ,[RF_ADJ_PREM]
           ,[RF_ADJ_PREM_ADDL_PRM]
           ,[RF_DEDUCTIBLE_AMT]
           ,[RF_DEDUCTIBLE_MODIFICATION]
           ,[RF_IRPM_MODIFICATION]
           ,[IM7455_DESC_PROP]
           ,[IM7455_PROP_VEHICLES]
           ,[IM7455_CAT_LIMIT]
           ,[IM7455_ADDL_DEBRIS]
           ,[IM7455_FRAUD_DECEIT]
           ,[IM7455_CONTRACT_PENALTY]
           ,[IM7455_EXPEDITING_EXP]
           ,[IM7455_FREIGHT_CHARGES]
           ,[IM7455_MOVING_EQUIP]
           ,[IM7455_NEWLY_ACQUIRED]
           ,[IM7455_OFF_BOARD_ELECT]
           ,[IM7455_ON_BOARD_ELECT]
           ,[IM7455_ON_BOARD_EXPEND]
           ,[IM7455_POLLUTANT_CLEANUP]
           ,[IM7455_REWARDS]
           ,[IM7455_DEDUCTIBLE]
           ,[IM7455_REPORTING_PERIOD]
           ,[IM7455_ADJUSTMENT_PERIOD]
           ,[IM7455_REPORTS]
           ,[IM7455_REPORTING_RATE]
           ,[IM7455_DEPOSIT_PREMIUM]
           ,[IM7455_MINIMUM_PREMIUM]
           ,[IM7455_COMMENT]
           ,[IM7456_DESC_PROP]
           ,[IM7456_PROP_VEHICLES]
           ,[IM7456_CAT_LIMIT]
           ,[IM7456_ADDL_DEBRIS]
           ,[IM7456_FREIGHT_CHARGES]
           ,[IM7456_NEWLY_ACQUIRED]
           ,[IM7456_POLLUTANT_CLEANUP]
           ,[IM7456_DEDUCTIBLE]
           ,[IM7456_COMMENT]
           ,[IM7472_TRAILER_BAILEE]
           ,[IM7472_TRAILER_INTERCHANGE]
           ,[IM7472_TRAILER_CAT_LIMIT]
           ,[IM7472_TRAILER_DEDUCTIBLE]
           ,[IM7469_PROP_SCH_TERM]
           ,[IM7469_PROP_UNSCH_TERM]
           ,[IM7469_PROP_VEHICLES]
           ,[IM7469_CAT_LIMIT]
           ,[IM7469_CONT_DEDUCTIBLE]
           ,[IM7486_PROP_TERMINAL]
           ,[IM7486_PROP_VEHICLES]
           ,[IM7486_CAT_LIMIT]
           ,[IM7486_REFRIG_DEDUCTIBLE]
           ,[AOP_PREMIUM]
           ,[TERRORISM_PREMIUM]
           ,[FLOOD_PREMIUM]
           ,[WIND_PREMIUM]
           ,[EARTHQUAKE_PREMIUM]
           ,[EB_PREMIUM]
           ,[IM7457_DESC_PROP]
           ,[IM7457_PROP_VEHICLES]
           ,[IM7457_PROP_TERM]
           ,[IM7457_CAT_LIMIT]
           ,[IM7457_DEDUCTIBLE]
           ,[IM7457_COMMENT]
           ,[DOT_NUMBER]
           ,[MC_NUMBER]
		)
	SELECT 
		  att_plcy.PLCY_NBR as PLCY_NBR
		  , st.[SUBID]
		  , st.[DRAGON_OBJECT_ID]
		  , st.[USER_SESSION_ID]
		  , st.[TRANSACTION_ID]
		  , st.[TIMESTAMP]
		  , st.[IM7455]
		  , st.[IM7456]
		  , st.[IM7469]
		  , st.[IM7472]
		  , st.[IM7486]
		  , st.[RF_PER_VEHICLE]
		  , st.[RF_NUM_VEHICLES]
		  , st.[RF_NUM_REF_VEHICLES]
		  , st.[RF_COMMODITY_CLASSIFICATION]
		  , st.[RF_COMMODITY_CLASS_INDEX]
		  , st.[RF_ANNUAL_GROSS_RECEIPTS]
		  , st.[RF_LOSS_COST]
		  , st.[RF_COMPANY_LOSS_COST]
		  , st.[RF_BASIC_LOAD]
		  , st.[RF_ADJ_PREM]
		  , st.[RF_ADJ_PREM_ADDL_PRM]
		  , st.[RF_DEDUCTIBLE_AMT]
		  , st.[RF_DEDUCTIBLE_MODIFICATION]
		  , st.[RF_IRPM_MODIFICATION]
		  , st.[IM7455_DESC_PROP]
		  , st.[IM7455_PROP_VEHICLES]
		  , st.[IM7455_CAT_LIMIT]
		  , st.[IM7455_ADDL_DEBRIS]
		  , st.[IM7455_FRAUD_DECEIT]
		  , st.[IM7455_CONTRACT_PENALTY]
		  , st.[IM7455_EXPEDITING_EXP]
		  , st.[IM7455_FREIGHT_CHARGES]
		  , st.[IM7455_MOVING_EQUIP]
		  , st.[IM7455_NEWLY_ACQUIRED]
		  , st.[IM7455_OFF_BOARD_ELECT]
		  , st.[IM7455_ON_BOARD_ELECT]
		  , st.[IM7455_ON_BOARD_EXPEND]
		  , st.[IM7455_POLLUTANT_CLEANUP]
		  , st.[IM7455_REWARDS]
		  , st.[IM7455_DEDUCTIBLE]
		  , st.[IM7455_REPORTING_PERIOD]
		  , st.[IM7455_ADJUSTMENT_PERIOD]
		  , st.[IM7455_REPORTS]
		  , st.[IM7455_REPORTING_RATE]
		  , st.[IM7455_DEPOSIT_PREMIUM]
		  , st.[IM7455_MINIMUM_PREMIUM]
		  , st.[IM7455_COMMENT]
		  , st.[IM7456_DESC_PROP]
		  , st.[IM7456_PROP_VEHICLES]
		  , st.[IM7456_CAT_LIMIT]
		  , st.[IM7456_ADDL_DEBRIS]
		  , st.[IM7456_FREIGHT_CHARGES]
		  , st.[IM7456_NEWLY_ACQUIRED]
		  , st.[IM7456_POLLUTANT_CLEANUP]
		  , st.[IM7456_DEDUCTIBLE]
		  , st.[IM7456_COMMENT]
		  , st.[IM7472_TRAILER_BAILEE]
		  , st.[IM7472_TRAILER_INTERCHANGE]
		  , st.[IM7472_TRAILER_CAT_LIMIT]
		  , st.[IM7472_TRAILER_DEDUCTIBLE]
		  , st.[IM7469_PROP_SCH_TERM]
		  , st.[IM7469_PROP_UNSCH_TERM]
		  , st.[IM7469_PROP_VEHICLES]
		  , st.[IM7469_CAT_LIMIT]
		  , st.[IM7469_CONT_DEDUCTIBLE]
		  , st.[IM7486_PROP_TERMINAL]
		  , st.[IM7486_PROP_VEHICLES]
		  , st.[IM7486_CAT_LIMIT]
		  , st.[IM7486_REFRIG_DEDUCTIBLE]
		  , st.[AOP_PREMIUM]
		  , st.[TERRORISM_PREMIUM]
		  , st.[FLOOD_PREMIUM]
		  , st.[WIND_PREMIUM]
		  , st.[EARTHQUAKE_PREMIUM]
		  , st.[EB_PREMIUM]
		  , st.[IM7457_DESC_PROP]
		  , st.[IM7457_PROP_VEHICLES]
		  , st.[IM7457_PROP_TERM]
		  , st.[IM7457_CAT_LIMIT]
		  , st.[IM7457_DEDUCTIBLE]
		  , st.[IM7457_COMMENT]
		  , st.[DOT_NUMBER]
		  , st.[MC_NUMBER]
	  FROM [AW_SRC].[darwin].[DW_POLICY_IMMTC] as st
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_IMMTC] y
						WHERE st.SUBID = y.SUBID
				)
				AND att_plcy.PLCY_NBR IS NOT NULL;
						
						
				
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

