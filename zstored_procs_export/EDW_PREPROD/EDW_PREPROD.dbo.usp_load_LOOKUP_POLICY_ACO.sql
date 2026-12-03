-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_ACO


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_ACO
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_ACO
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_ACO.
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

-- LOOKUP_DRAGON_POLICY_ACO 
	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ACO];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ACO]
		   ([PLCY_NBR]
		   , [SUBID]
		   , [DRAGON_OBJECT_ID]
		   , [USER_SESSION_ID]
		   , [TRANSACTION_ID]
		   , [TIMESTAMP]
		   , [LIMIT_DO]
		   , [LIMIT_EPL]
		   , [LIMIT_EPL_THD_PARTY]
		   , [LIMIT_FIDUCIARY]
		   , [LIMIT_CRIME_A]
		   , [LIMIT_CRIME_B]
		   , [LIMIT_CRIME_C]
		   , [LIMIT_CRIME_D]
		   , [LIMIT_CRIME_E]
		   , [LIMIT_CRIME_F]
		   , [LIMIT_CRIME_G]
		   , [LIMIT_CRIME_H]
		   , [LIMIT_CRIME_AGGREGATE]
		   , [LIMIT_DO_DEDICATED_COV]
		   , [LIMIT_DO_DERIV_DEMAND]
		   , [LIMIT_DO_STRATEG_RESPON]
		   , [LIMIT_FID_VOLUNT_COMPLIANCE]
		   , [LIMIT_FIDUCIARY_HIPAA]
		   , [LIMIT_CRIME_RESTOR_EXPENSE]
		   , [LIMIT_CRIME_AUTHENT_EXPENSE]
		   , [LIMIT_DO_PUNITIVE_DAMAGES]
		   , [LIMIT_EPL_PUNITIVE_DAMAGES]
		   , [LIMIT_DO_PUNIT_DAMAG_W_EPL]
		   , [LIMIT_DO_ANTITRUST]
		   , [LIMIT_DO_REGULATORY_CLAIMS]
		   , [LIMIT_DO_HIPAA]
		   , [LIMIT_DO_CRISIS_EVENT]
		   , [LIMIT_DO_EMTALA]
		   , [LIMIT_DO_IRS_ACTIONS]
		   , [LIMIT_DO_EXCESS_BENEFITS]
		   , [LIMIT_EPL_FLSA]
		   , [RETENTION_DO_B]
		   , [RETENTION_EPL]
		   , [RETENTION_FIDUCIARY]
		   , [DEDUCTIBLE_CRIME_A]
		   , [DEDUCTIBLE_CRIME_B]
		   , [DEDUCTIBLE_CRIME_C]
		   , [DEDUCTIBLE_CRIME_D]
		   , [DEDUCTIBLE_CRIME_E]
		   , [DEDUCTIBLE_CRIME_F]
		   , [DEDUCTIBLE_CRIME_G]
		   , [DEDUCTIBLE_CRIME_H]
		   , [DO_PURCHASED]
		   , [EPL_PURCHASED]
		   , [FID_PURCHASED]
		   , [MCEO_PURCHASED]
		   , [CRIME_PURCHASED]
		   , [MEDMAL_PURCHASED]
		   , [ASSETS]
		   , [REVENUE]
		   , [FTE]
		   , [PLAN_PARTICIPANTS]
		   , [PLAN_ASSETS]
		   , [MCEO_PREMIUM]
		   , [CRIME_A_PREMIUM]
		   , [CRIME_B_PREMIUM]
		   , [CRIME_C_PREMIUM]
		   , [CRIME_D_PREMIUM]
		   , [CRIME_E_PREMIUM]
		   , [CRIME_F_PREMIUM]
		   , [CRIME_G_PREMIUM]
		   , [CRIME_H_PREMIUM]
		   , [CRIME_TOTAL_PREMIUM]
		   , [FID_PREMIUM]
		   , [EPL_PREMIUM]
		   , [DO_PREMIUM]
		   , [DO_DEDICATED_PREMIUM]
		   , [MEDMAL_PREMIUM]
		   , [TOTAL_NUM_EMPLOYEES]
		   , [CLASS_OF_BUSINESS]
		   , [TYPE_OF_ORGANIZATION]
		   , [TECH_PRIV403_PURCHASED]
		   , [DO_RETEN_EACH_CLAIM]
		   , [DO_ANTI_TRUST_CLAIM_RETEN]
		   , [DO_REGULAT_CLAIM_RETEN]
		   , [LIMIT_REG_CL]
		   , [RETENTION_REG_CL]
		   , [LIMIT_REG_CL_HIPAA]
		   , [RETENTION_REG_CL_HIPAA]
		   , [LIMIT_REG_CL_EMTALA]
		   , [RETENTION_REG_CL_EMTALA]
		   , [LIMIT_AGG_POLICY_SHARED]
		   , [LIMIT_EO]
		   , [LIMIT_AGG_DO]
		   , [LIMIT_AGG_EPL]
		   , [LIMIT_AGG_EO]
		   , [RETENTION_EO] 
		 )
		SELECT									
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.SUBID
			, st.DRAGON_OBJECT_ID
			, st.USER_SESSION_ID
			, st.TRANSACTION_ID
			, st.TIMESTAMP
			, st.LIMIT_DO
			, st.LIMIT_EPL
			, st.LIMIT_EPL_THD_PARTY
			, st.LIMIT_FIDUCIARY
			, st.LIMIT_CRIME_A
			, st.LIMIT_CRIME_B
			, st.LIMIT_CRIME_C
			, st.LIMIT_CRIME_D
			, st.LIMIT_CRIME_E
			, st.LIMIT_CRIME_F
			, st.LIMIT_CRIME_G
			, st.LIMIT_CRIME_H
			, st.LIMIT_CRIME_AGGREGATE
			, st.LIMIT_DO_DEDICATED_COV
			, st.LIMIT_DO_DERIV_DEMAND
			, st.LIMIT_DO_STRATEG_RESPON
			, st.LIMIT_FID_VOLUNT_COMPLIANCE
			, st.LIMIT_FIDUCIARY_HIPAA
			, st.LIMIT_CRIME_RESTOR_EXPENSE
			, st.LIMIT_CRIME_AUTHENT_EXPENSE
			, st.LIMIT_DO_PUNITIVE_DAMAGES
			, st.LIMIT_EPL_PUNITIVE_DAMAGES
			, st.LIMIT_DO_PUNIT_DAMAG_W_EPL
			, st.LIMIT_DO_ANTITRUST
			, st.LIMIT_DO_REGULATORY_CLAIMS
			, st.LIMIT_DO_HIPAA
			, st.LIMIT_DO_CRISIS_EVENT
			, st.LIMIT_DO_EMTALA
			, st.LIMIT_DO_IRS_ACTIONS
			, st.LIMIT_DO_EXCESS_BENEFITS
			, st.LIMIT_EPL_FLSA
			, st.RETENTION_DO_B
			, st.RETENTION_EPL
			, st.RETENTION_FIDUCIARY
			, st.DEDUCTIBLE_CRIME_A
			, st.DEDUCTIBLE_CRIME_B
			, st.DEDUCTIBLE_CRIME_C
			, st.DEDUCTIBLE_CRIME_D
			, st.DEDUCTIBLE_CRIME_E
			, st.DEDUCTIBLE_CRIME_F
			, st.DEDUCTIBLE_CRIME_G
			, st.DEDUCTIBLE_CRIME_H
			, st.DO_PURCHASED
			, st.EPL_PURCHASED
			, st.FID_PURCHASED
			, st.MCEO_PURCHASED
			, st.CRIME_PURCHASED
			, st.MEDMAL_PURCHASED
			, st.ASSETS
			, st.REVENUE
			, st.FTE
			, st.PLAN_PARTICIPANTS
			, st.PLAN_ASSETS
			, st.MCEO_PREMIUM
			, st.CRIME_A_PREMIUM
			, st.CRIME_B_PREMIUM
			, st.CRIME_C_PREMIUM
			, st.CRIME_D_PREMIUM
			, st.CRIME_E_PREMIUM
			, st.CRIME_F_PREMIUM
			, st.CRIME_G_PREMIUM
			, st.CRIME_H_PREMIUM
			, st.CRIME_TOTAL_PREMIUM
			, st.FID_PREMIUM
			, st.EPL_PREMIUM
			, st.DO_PREMIUM
			, st.DO_DEDICATED_PREMIUM
			, st.MEDMAL_PREMIUM
			, st.TOTAL_NUM_EMPLOYEES
			, st.CLASS_OF_BUSINESS		
			, st.TYPE_OF_ORGANIZATION	
			, st.TECH_PRIV403_PURCHASED	
			, st.DO_RETEN_EACH_CLAIM
			, st.DO_ANTI_TRUST_CLAIM_RETEN
			, st.DO_REGULAT_CLAIM_RETEN
			, st.LIMIT_REG_CL
			, st.RETENTION_REG_CL
			, st.LIMIT_REG_CL_HIPAA
			, st.RETENTION_REG_CL_HIPAA
			, st.LIMIT_REG_CL_EMTALA
			, st.RETENTION_REG_CL_EMTALA
			, st.LIMIT_AGG_POLICY_SHARED
			, st.LIMIT_EO
			, st.LIMIT_AGG_DO
			, st.LIMIT_AGG_EPL
			, st.LIMIT_AGG_EO
			, st.RETENTION_EO

		FROM [AW_SRC].[darwin].[DW_POLICY_ACO] AS st 
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   st.transaction_id = ( SELECT     MAX(ISNULL(y.transaction_id, 0))
												FROM [AW_SRC].[darwin].[DW_POLICY_ACO] y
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

