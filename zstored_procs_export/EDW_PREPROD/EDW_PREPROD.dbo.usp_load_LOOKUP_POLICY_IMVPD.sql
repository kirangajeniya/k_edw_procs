-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_IMVPD


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_IMVPD
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_IMVPD
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_IMVPD.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
	**		01/28/2019	Tom Pickrell	 add DOT_NUMBER & MC_NUMBER fields
	**		11/04/2020	CDA					add reporting_period thru TRAIL_INTCHG_PREMIUM_INC
	**		03/21/2022	Sonal Pathak	 SD-178652 Add new fields based on reporting request
 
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

-- LOOKUP_DRAGON_POLICY_IMVPD

	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMVPD] ;

	WITH CTE_Sum_Basis AS
	(
		SELECT st.[SUBID]
					  ,	SUM(TRY_CONVERT(NUMERIC(18,2), TEXT5)) as [RATE_EXP_BASIS_SUM]
					  FROM
			SRC_DRW_DB.dbo.DW_POLICY_1TOM st
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
							AND att_plcy.END_DATE = '12/31/9999'
							WHERE   
							TYPE in ('IMVPD Specific Vehicles')
							AND st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
									FROM  SRC_DRW_DB.dbo.DW_POLICY_1TOM y
									WHERE st.SUBID = y.SUBID
									AND TYPE IN ('IMVPD Specific Vehicles') 
							)
							AND att_plcy.PLCY_NBR IS NOT NULL
			GROUP BY st.[SUBID]
	)
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_IMVPD]
           (
           	[PLCY_NBR]
		   ,[SUBID]
		   ,[DRAGON_OBJECT_ID]
		   ,[USER_SESSION_ID]
		   ,[TRANSACTION_ID]
		   ,[TIMESTAMP]
		   ,[POLICY_INSURANCE_LIMIT]
		   ,[OWNED_TRACTANDTRUC_LIMIT]
		   ,[OWNER_OPERATOR_LIMIT]
		   ,[OWNED_TRAILORS_LIMIT]
		   ,[PRIVATE_PASSENGER_LIMIT]
		   ,[TRAILOR_INTERCHANGE_LIMIT]
		   ,[LOC_ONLYYARD_LIMIT]
		   ,[SPECIAL_DESC_VEHICLE_LIMIT]
		   ,[TOWING_LIMIT]
		   ,[OWNED_TRACTANDTRUC_AGGR_DED]
		   ,[OWNER_OPERATOR_AGGR_DED]
		   ,[OWNED_TRAILORS_DED]
		   ,[PRIVATE_PASSENGER_DED]
		   ,[TRAILOR_INTERCHANGE_DED]
		   ,[LOC_ONLYYARD_DED]
		   ,[SPECIAL_DESC_VEHICLE_DED]
		   ,[TOWING_DED]
		   ,[DOT_NUMBER]
		   ,[MC_NUMBER]
			,REPORTING_PERIOD
			,PREMIUM_ADJUSTMENT_PERIOD
			,APPLICATION_OF_DEDUCTIBLE
			,OWN_VEH_LIMIT
			,OWN_VEH_DEDUCTIBLE
			,OWN_VEH_RATE_FACTOR
			,OWN_VEH_RATE_EXP_BASIS
			,OWN_VEH_RATE_EXP_INC
			,OWN_VEH_PREMIUM_INC
			,OWN_OPERATOR_LIMIT
			,OWN_OPERATOR_DEDUCTIBLE
			,OWN_OPERATOR_RATE_FACTOR
			,OWN_OPERATOR_RATE_EXP_BASIS
			,OWN_OPERATOR_RATE_EXP_INC
			,OWN_OPERATOR_PREMIUM_INC
			,OWN_TRAILER_LIMIT
			,OWN_TRAILER_DEDUCTIBLE
			,OWN_TRAILER_RATE_FACTOR
			,OWN_TRAILER_RATE_EXP_BASIS
			,OWN_TRAILER_RATE_EXP_INC
			,OWN_TRAILER_PREMIUM_INC
			,OWN_PRIV_PASS_LIMIT
			,OWN_PRIV_PASS_DEDUCTIBLE
			,OWN_PRIV_PASS_RATE_FACTOR
			,OWN_PRIV_PASS_RATE_EXP_BASIS
			,OWN_PRIV_PASS_RATE_EXP_INC
			,OWN_PRIV_PASS_PREMIUM_INC
			,TRAIL_INTCHG_LIMIT
			,TRAIL_INTCHG_DEDUCTIBLE
			,TRAIL_INTCHG_RATE_FACTOR
			,TRAIL_INTCHG_RATE_EXP_BASIS
			,TRAIL_INTCHG_RATE_EXP_INC
			,TRAIL_INTCHG_PREMIUM_INC
			,TOWING_RATE_FACTOR
			,TOWING_RATE_BASIS
			,TOWING_RATE_BASIS_INC
			,TOWING_PREMIUM_INC
			,TOWING_DISP_FORM_QUOTE_BINDER
			,TEMP_HIRED_LIMIT
			,TEMP_HIRED_DED
			,TEMP_HIRED_RATE_FACTOR
			,TEMP_HIRED_RATE_BASIS
			,TEMP_HIRED_RATE_BASIS_INC
			,TEMP_HIRED_PREMIUM_INC
			,TEMP_HIRED_AGG_LIMIT
			,POLLUTN_LIMIT
			,POLLUTN_DED
			,POLLUTN_RATE_FACTOR
			,POLLUTN_RATE_BASIS
			,POLLUTN_RATE_BASIS_INC
			,POLLUTN_PREMIUM_INC
			,POLLUTN_DISP_FORM_QUOTE_BINDER
			,MAX_LMT_OWNED_LEASED_VEH
			,MAX_LMT_OWNER_OPERATOR
			,MAX_LMT_OWNED_LEASED_TRAILER
			,MAX_LMT_PRIVATE_PASSENGER
			,MAX_LMT_SPECIFICALLY_DESC_VEH
			,COMP_COVERAGE
			,SPECIFIED_LOSS_COVERAGE
			,COLLISION_COVERAGE
			,LEASE_GAP_COVERAGE
			,SPEC_VEH_EXP_BASIS_SUM
	)
	SELECT 
		  att_plcy.PLCY_NBR as PLCY_NBR
		  , st.[SUBID]
		  , st.[DRAGON_OBJECT_ID]
		  , st.[USER_SESSION_ID]
		  , st.[TRANSACTION_ID]
		  , st.[TIMESTAMP]
		  , st.[POLICY_INSURANCE_LIMIT]
		  , st.[OWNED_TRACTANDTRUC_LIMIT]
		  , st.[OWNER_OPERATOR_LIMIT]
		  , st.[OWNED_TRAILORS_LIMIT]
		  , st.[PRIVATE_PASSENGER_LIMIT]
		  , st.[TRAILOR_INTERCHANGE_LIMIT]
		  , st.[LOC_ONLYYARD_LIMIT]
		  , st.[SPECIAL_DESC_VEHICLE_LIMIT]
		  , st.[TOWING_LIMIT]
		  , st.[OWNED_TRACTANDTRUC_AGGR_DED]
		  , st.[OWNER_OPERATOR_AGGR_DED]
		  , st.[OWNED_TRAILORS_DED]
		  , st.[PRIVATE_PASSENGER_DED]
		  , st.[TRAILOR_INTERCHANGE_DED]
		  , st.[LOC_ONLYYARD_DED]
		  , st.[SPECIAL_DESC_VEHICLE_DED]
		  , st.[TOWING_DED]	  
		  , st.[DOT_NUMBER]
		  , st.[MC_NUMBER]
			,st.REPORTING_PERIOD
			,st.PREMIUM_ADJUSTMENT_PERIOD
			,st.APPLICATION_OF_DEDUCTIBLE
			,st.OWN_VEH_LIMIT
			,st.OWN_VEH_DEDUCTIBLE
			,st.OWN_VEH_RATE_FACTOR
			,st.OWN_VEH_RATE_EXP_BASIS
			,st.OWN_VEH_RATE_EXP_INC
			,st.OWN_VEH_PREMIUM_INC
			,st.OWN_OPERATOR_LIMIT
			,st.OWN_OPERATOR_DEDUCTIBLE
			,st.OWN_OPERATOR_RATE_FACTOR
			,st.OWN_OPERATOR_RATE_EXP_BASIS
			,st.OWN_OPERATOR_RATE_EXP_INC
			,st.OWN_OPERATOR_PREMIUM_INC
			,st.OWN_TRAILER_LIMIT
			,st.OWN_TRAILER_DEDUCTIBLE
			,st.OWN_TRAILER_RATE_FACTOR
			,st.OWN_TRAILER_RATE_EXP_BASIS
			,st.OWN_TRAILER_RATE_EXP_INC
			,st.OWN_TRAILER_PREMIUM_INC
			,st.OWN_PRIV_PASS_LIMIT
			,st.OWN_PRIV_PASS_DEDUCTIBLE
			,st.OWN_PRIV_PASS_RATE_FACTOR
			,st.OWN_PRIV_PASS_RATE_EXP_BASIS
			,st.OWN_PRIV_PASS_RATE_EXP_INC
			,st.OWN_PRIV_PASS_PREMIUM_INC
			,st.TRAIL_INTCHG_LIMIT
			,st.TRAIL_INTCHG_DEDUCTIBLE
			,st.TRAIL_INTCHG_RATE_FACTOR
			,st.TRAIL_INTCHG_RATE_EXP_BASIS
			,st.TRAIL_INTCHG_RATE_EXP_INC
			,st.TRAIL_INTCHG_PREMIUM_INC
			,st.TOWING_RATE_FACTOR
			,st.TOWING_RATE_BASIS
			,st.TOWING_RATE_BASIS_INC
			,st.TOWING_PREMIUM_INC
			,st.TOWING_DISP_FORM_QUOTE_BINDER
			,st.TEMP_HIRED_LIMIT
			,st.TEMP_HIRED_DED
			,st.TEMP_HIRED_RATE_FACTOR
			,st.TEMP_HIRED_RATE_BASIS
			,st.TEMP_HIRED_RATE_BASIS_INC
			,st.TEMP_HIRED_PREMIUM_INC
			,st.TEMP_HIRED_AGG_LIMIT
			,st.POLLUTN_LIMIT
			,st.POLLUTN_DED
			,st.POLLUTN_RATE_FACTOR
			,st.POLLUTN_RATE_BASIS
			,st.POLLUTN_RATE_BASIS_INC
			,st.POLLUTN_PREMIUM_INC
			,st.POLLUTN_DISP_FORM_QUOTE_BINDER
			,st.MAX_LMT_OWNED_LEASED_VEH
			,st.MAX_LMT_OWNER_OPERATOR
			,st.MAX_LMT_OWNED_LEASED_TRAILER
			,st.MAX_LMT_PRIVATE_PASSENGER
			,st.MAX_LMT_SPECIFICALLY_DESC_VEH
			,st.COMP_COVERAGE
			,st.SPECIFIED_LOSS_COVERAGE
			,st.COLLISION_COVERAGE
			,st.LEASE_GAP_COVERAGE
			,CONVERT(VARCHAR(500), Basis.RATE_EXP_BASIS_SUM) AS SPEC_VEH_EXP_BASIS_SUM
	  FROM [AW_SRC].[darwin].[DW_POLICY_IMVPD] as st
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
				AND att_plcy.END_DATE = '12/31/9999'
		LEFT OUTER JOIN CTE_Sum_Basis as Basis
				ON st.SUBID = Basis.SUBID
		WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_IMVPD] y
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

