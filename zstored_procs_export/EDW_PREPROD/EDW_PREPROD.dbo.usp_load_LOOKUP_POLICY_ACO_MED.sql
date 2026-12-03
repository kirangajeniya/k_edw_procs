-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_ACO_MED


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_ACO_MED
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_ACO_MED
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_ACO_MED.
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


-- LOOKUP_DRAGON_POLICY_ACO_MED
			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ACO_MED];
			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_ACO_MED]
			  (
				   [PLCY_NBR]
				   ,[SUBID]
				   ,[DRAGON_OBJECT_ID]
				   ,[USER_SESSION_ID]
				   ,[TRANSACTION_ID]
				   ,[TIMESTAMP]
				   ,[MM_INPATIENT_SURGERY]
				   ,[MM_OP_SURGERY]
				   ,[MM_DELIVERIES]
				   ,[MM_ER_VISITS]
				   ,[MM_OTHER_OP_VISITS]
				   ,[MM_PSYCHIATRIC_VISITS]
				   ,[MM_HOME_H_VISITS]
				   ,[MM_CLASS_1]
				   ,[MM_CLASS_1A]
				   ,[MM_CLASS_2A]
				   ,[MM_CLASS_2B]
				   ,[MM_CLASS_3]
				   ,[MM_PA]
				   ,[MM_NURSE_MW]
				   ,[MM_NURSE_ANTH]
				   ,[MM_ACTUAL_NUM_OF_BEDS]
				   ,[MM_BED_EQUIVALENTS]
				   ,[MM_ACUTE_CARE_BEDS]
				   ,[MM_BASSINETS]
				   ,[MM_LTCARE_BEDS]
				   ,[MM_REHAB_BEDS]
				   ,[MM_PSYCHIATRIC_BEDS]
				   ,[MM_CHEMICAL_DEP_BEDS]
				   ,[MM_CLASS_4]
				   ,[MM_CLASS_5]
				   ,[MM_CLASS_6]
				   ,[MM_CLASS_7]
				   ,[MM_CLASS_8]
				   ,[MM_CLASS_9]
				   ,[MM_CLASS_1_CM1]
				   ,[MM_CLASS_1_CM2]
				   ,[MM_CLASS_1_CM3]
				   ,[MM_CLASS_1_CM4]
				   ,[MM_CLASS_1_CM5]
				   ,[MM_CLASS_1A_CM1]
				   ,[MM_CLASS_1A_CM2]
				   ,[MM_CLASS_1A_CM3]
				   ,[MM_CLASS_1A_CM4]
				   ,[MM_CLASS_1A_CM5]
				   ,[MM_CLASS_2A_CM1]
				   ,[MM_CLASS_2A_CM2]
				   ,[MM_CLASS_2A_CM3]
				   ,[MM_CLASS_2A_CM4]
				   ,[MM_CLASS_2A_CM5]
				   ,[MM_CLASS_2B_CM1]
				   ,[MM_CLASS_2B_CM2]
				   ,[MM_CLASS_2B_CM3]
				   ,[MM_CLASS_2B_CM4]
				   ,[MM_CLASS_2B_CM5]
				   ,[MM_CLASS_3_CM1]
				   ,[MM_CLASS_3_CM2]
				   ,[MM_CLASS_3_CM3]
				   ,[MM_CLASS_3_CM4]
				   ,[MM_CLASS_3_CM5]
				   ,[MM_CLASS_4_CM1]
				   ,[MM_CLASS_4_CM2]
				   ,[MM_CLASS_4_CM3]
				   ,[MM_CLASS_4_CM4]
				   ,[MM_CLASS_4_CM5]
				   ,[MM_CLASS_5_CM1]
				   ,[MM_CLASS_5_CM2]
				   ,[MM_CLASS_5_CM3]
				   ,[MM_CLASS_5_CM4]
				   ,[MM_CLASS_5_CM5]
				   ,[MM_CLASS_6_CM1]
				   ,[MM_CLASS_6_CM2]
				   ,[MM_CLASS_6_CM3]
				   ,[MM_CLASS_6_CM4]
				   ,[MM_CLASS_6_CM5]
				   ,[MM_CLASS_7_CM1]
				   ,[MM_CLASS_7_CM2]
				   ,[MM_CLASS_7_CM3]
				   ,[MM_CLASS_7_CM4]
				   ,[MM_CLASS_7_CM5]
				   ,[MM_CLASS_8_CM1]
				   ,[MM_CLASS_8_CM2]
				   ,[MM_CLASS_8_CM3]
				   ,[MM_CLASS_8_CM4]
				   ,[MM_CLASS_8_CM5]
				   ,[MM_CLASS_9_CM1]
				   ,[MM_CLASS_9_CM2]
				   ,[MM_CLASS_9_CM3]
				   ,[MM_CLASS_9_CM4]
				   ,[MM_CLASS_9_CM5]
				   ,[MM_TREATY_ALLOCATION]
				   ,[MM_PROF_LIABILITY_INDIV_LIMIT]
				   ,[MM_PROF_LIAB_AGGREG_LIMIT]
				   ,[MM_PROF_LIAB_INDIV_DEDUCT]
				   ,[MM_PROF_LIAB_AGGREG_DEDUCT]
				   ,[MM_GL_OCCURRENCE_INDIV_LIMIT]
				   ,[MM_GL_OCCURRENCE_AGG_LIMIT]
				   ,[MM_GL_OCCURRENCE_INDIV_DED]
				   ,[MM_GL_OCCURRENCE_AGG_DED]
				   ,[MM_MALPRACTICE_AGGREG_LIMIT]
				   ,[MM_MEDICAL_PAY_LIMIT]
				   ,[MM_FIRE_DAMAGE_LIMIT]
				   ,[MM_FIRE_DAMAGE_DEDUCT]
				   ,[MM_INDIV_PHYCIS_AGGREG_LIMIT]
				   ,[MM_INDIV_PHYCIS_INDIV_LIMIT]
				   ,[MM_INDIV_PHYCIS_CLAIM_LIMIT]
				   ,[MM_AGGR_LIMIT_SEPAR_LOC]
				   ,[MM_INDIV_LIMIT_PHYSIC]
				   ,[MM_PROF_LIAB_REQUESTED]
				   ,[MM_GENN_LIAB_REQUESTED]
				   ,[MM_FIRE_DAMAGE_REQUESTED]
				   ,[MM_MED_PAY_REQUESTED]
				   ,[MM_MED_MAL_PREMIUM_INPUT]
				   ,[MM_GL_CLAIM_MADE_INDIV_LIMIT]
				   ,[MM_GL_CLAIM_MADE_AGG_LIMIT]
				   ,[MM_GL_CLAIM_MADE_INDIV_DED]
				   ,[MM_GL_CLAIM_MADE_AGG_DED]
			)
			SELECT 						
			  att_plcy.PLCY_NBR as PLCY_NBR
			  , st.SUBID
			  , st.[DRAGON_OBJECT_ID]
			  , st.[USER_SESSION_ID]
			  , st.[TRANSACTION_ID]
			  , st.[TIMESTAMP]
			  , st.[MM_INPATIENT_SURGERY]
			  , st.[MM_OP_SURGERY]
			  , st.[MM_DELIVERIES]
			  , st.[MM_ER_VISITS]
			  , st.[MM_OTHER_OP_VISITS]
			  , st.[MM_PSYCHIATRIC_VISITS]
			  , st.[MM_HOME_H_VISITS]
			  , st.[MM_CLASS_1]
			  , st.[MM_CLASS_1A]
			  , st.[MM_CLASS_2A]
			  , st.[MM_CLASS_2B]
			  , st.[MM_CLASS_3]
			  , st.[MM_PA]
			  , st.[MM_NURSE_MW]
			  , st.[MM_NURSE_ANTH]
			  , st.[MM_ACTUAL_NUM_OF_BEDS]
			  , st.[MM_BED_EQUIVALENTS]
			  , st.[MM_ACUTE_CARE_BEDS]
			  , st.[MM_BASSINETS]
			  , st.[MM_LTCARE_BEDS]
			  , st.[MM_REHAB_BEDS]
			  , st.[MM_PSYCHIATRIC_BEDS]
			  , st.[MM_CHEMICAL_DEP_BEDS]
			  , st.[MM_CLASS_4]
			  , st.[MM_CLASS_5]
			  , st.[MM_CLASS_6]
			  , st.[MM_CLASS_7]
			  , st.[MM_CLASS_8]
			  , st.[MM_CLASS_9]
			  , st.[MM_CLASS_1_CM1]
			  , st.[MM_CLASS_1_CM2]
			  , st.[MM_CLASS_1_CM3]
			  , st.[MM_CLASS_1_CM4]
			  , st.[MM_CLASS_1_CM5]
			  , st.[MM_CLASS_1A_CM1]
			  , st.[MM_CLASS_1A_CM2]
			  , st.[MM_CLASS_1A_CM3]
			  , st.[MM_CLASS_1A_CM4]
			  , st.[MM_CLASS_1A_CM5]
			  , st.[MM_CLASS_2A_CM1]
			  , st.[MM_CLASS_2A_CM2]
			  , st.[MM_CLASS_2A_CM3]
			  , st.[MM_CLASS_2A_CM4]
			  , st.[MM_CLASS_2A_CM5]
			  , st.[MM_CLASS_2B_CM1]
			  , st.[MM_CLASS_2B_CM2]
			  , st.[MM_CLASS_2B_CM3]
			  , st.[MM_CLASS_2B_CM4]
			  , st.[MM_CLASS_2B_CM5]
			  , st.[MM_CLASS_3_CM1]
			  , st.[MM_CLASS_3_CM2]
			  , st.[MM_CLASS_3_CM3]
			  , st.[MM_CLASS_3_CM4]
			  , st.[MM_CLASS_3_CM5]
			  , st.[MM_CLASS_4_CM1]
			  , st.[MM_CLASS_4_CM2]
			  , st.[MM_CLASS_4_CM3]
			  , st.[MM_CLASS_4_CM4]
			  , st.[MM_CLASS_4_CM5]
			  , st.[MM_CLASS_5_CM1]
			  , st.[MM_CLASS_5_CM2]
			  , st.[MM_CLASS_5_CM3]
			  , st.[MM_CLASS_5_CM4]
			  , st.[MM_CLASS_5_CM5]
			  , st.[MM_CLASS_6_CM1]
			  , st.[MM_CLASS_6_CM2]
			  , st.[MM_CLASS_6_CM3]
			  , st.[MM_CLASS_6_CM4]
			  , st.[MM_CLASS_6_CM5]
			  , st.[MM_CLASS_7_CM1]
			  , st.[MM_CLASS_7_CM2]
			  , st.[MM_CLASS_7_CM3]
			  , st.[MM_CLASS_7_CM4]
			  , st.[MM_CLASS_7_CM5]
			  , st.[MM_CLASS_8_CM1]
			  , st.[MM_CLASS_8_CM2]
			  , st.[MM_CLASS_8_CM3]
			  , st.[MM_CLASS_8_CM4]
			  , st.[MM_CLASS_8_CM5]
			  , st.[MM_CLASS_9_CM1]
			  , st.[MM_CLASS_9_CM2]
			  , st.[MM_CLASS_9_CM3]
			  , st.[MM_CLASS_9_CM4]
			  , st.[MM_CLASS_9_CM5]
			  , st.[MM_TREATY_ALLOCATION]
			  , st.[MM_PROF_LIABILITY_INDIV_LIMIT]
			  , st.[MM_PROF_LIAB_AGGREG_LIMIT]
			  , st.[MM_PROF_LIAB_INDIV_DEDUCT]
			  , st.[MM_PROF_LIAB_AGGREG_DEDUCT]
			  , st.[MM_GL_OCCURRENCE_INDIV_LIMIT]
			  , st.[MM_GL_OCCURRENCE_AGG_LIMIT]
			  , st.[MM_GL_OCCURRENCE_INDIV_DED]
			  , st.[MM_GL_OCCURRENCE_AGG_DED]
			  , st.[MM_MALPRACTICE_AGGREG_LIMIT]
			  , st.[MM_MEDICAL_PAY_LIMIT]
			  , st.[MM_FIRE_DAMAGE_LIMIT]
			  , st.[MM_FIRE_DAMAGE_DEDUCT]
			  , st.[MM_INDIV_PHYCIS_AGGREG_LIMIT]
			  , st.[MM_INDIV_PHYCIS_INDIV_LIMIT]
			  , st.[MM_INDIV_PHYCIS_CLAIM_LIMIT]
			  , st.[MM_AGGR_LIMIT_SEPAR_LOC]
			  , st.[MM_INDIV_LIMIT_PHYSIC]
			  , st.[MM_PROF_LIAB_REQUESTED]
			  , st.[MM_GENN_LIAB_REQUESTED]
			  , st.[MM_FIRE_DAMAGE_REQUESTED]
			  , st.[MM_MED_PAY_REQUESTED]
			  , st.[MM_MED_MAL_PREMIUM_INPUT]
			  , st.[MM_GL_CLAIM_MADE_INDIV_LIMIT]
			  , st.[MM_GL_CLAIM_MADE_AGG_LIMIT]
			  , st.[MM_GL_CLAIM_MADE_INDIV_DED]
			  , st.[MM_GL_CLAIM_MADE_AGG_DED]

		  FROM  [AW_SRC].[darwin].[DW_POLICY_ACO_MED] as st
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
					AND att_plcy.END_DATE = '12/31/9999'
			WHERE   st.transaction_id = ( SELECT     MAX(ISNULL(y.transaction_id, 0))
					FROM  [AW_SRC].[darwin].[DW_POLICY_ACO_MED] y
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

