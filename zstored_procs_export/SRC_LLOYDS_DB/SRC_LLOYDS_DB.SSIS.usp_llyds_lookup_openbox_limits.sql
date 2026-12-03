-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_openbox_limits


CREATE PROCEDURE [SSIS].[usp_llyds_lookup_openbox_limits]
AS 

/**********************************************************************************
**     Name:    SSIS.usp_llyds_lookup_openbox_limits.sql
**     Desc:    Build Lookup tables for LOOKUP_OPENBOX_LIMITS. This needs to run before LOOKUP_LLOYDS_OPENBOX	
**     Tables:  
**	 	   
**		   SRC_LLOYDS_DB.lkp.LOOKUP_OPENBOX_LIMITS
**
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		08/04/2011	Rohit Motiani   Initial Version
**		09/14/2011	Rohit Motiani   Added logic for Average Limit Basis
**		11/06/2012	Paul Creedon	Added excess roe
**    	25/06/2015  Paul Creedon  	take dlimitroe into account in limit rank
**********************************************************************************/




    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
    SET @v_process_name = 'SSIS.usp_llyds_lookup_openbox_limits'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */

			DECLARE @vs_print_message NVARCHAR(2000)= ''

			TRUNCATE TABLE SRC_LLOYDS_DB.lkp.LOOKUP_OPENBOX_LIMITS

			/**************************************
			Get Reporting level Policy Limits
			**************************************/
			;
			WITH    CTE_PolicySectionLimits
					  AS ( SELECT   sSectionReference ,
									lOriginalPolicySectionKey ,
									lPolicySectionKey ,
									dlimit ,
									dSLExcessROE,
									dlimitROE ,
									lSLLimitCcyKey ,
									dExcessOf ,
									dExposureT ,
									dExposureS ,
									dExposureW ,
									dDeductible,
									TypeOfLimitBasisCode
									
						   FROM     ( SELECT    PS.sSectionReference,
												PS.lOriginalPolicySectionKey,
												PSL.lPolicySectionKey,
												PSL.dLimit,
												PSL.dLimitROE,
												dSLExcessROE,
												lSLLimitCcyKey,
												PSL.dExcessOf,
												PSL.dExposureT,
												PSL.dExposureS,
												PSL.dExposureW,
												PSL.dDeductible,
												TOL.scode AS TypeOfLimitBasisCode,
												ROW_NUMBER() OVER (PARTITION BY PSL.lPolicySectionKey,TOL.scode ORDER BY PSL.dLimit / isnull(psl.dlimitroe,1) DESC) AS RowNum
									  FROM      SRC_LLoyds_DB.dbo.PolicySectionLimit PSL
												INNER JOIN SRC_LLOYDS_DB.dbo.Typeoflimitbasis TOL ON PSL.lSLTypeOfLimitBasisKey = TOL.lTypeOfLimitBasisKey--on Type Of Basis Limit Key
												INNER JOIN SRC_LLoyds_DB.dbo.PolicySection PS ON PS.lPolicySectionKey = PSL.lPolicySectionKey--on Policy Section
												JOIN SRC_LLoyds_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey--on Policy Activity
												JOIN SRC_LLoyds_DB.dbo.Policy PO ON lActivePolicyActivityKey = PA.lPolicyActivityKey--get only active Policy Activity
									  WHERE     TOL.scode IN ('RPL','AVG')--Reporting Policy Limit
			                          
									) u
						   WHERE    RowNum = 1---get the highest limit for  limit basis if there are more than 1
						   UNION ALL
						   SELECT   sSectionReference ,
									lOriginalPolicySectionKey ,
									lPolicySectionKey ,
									dlimit ,
									dlimitROE ,
									dSLExcessROE,
									lSLLimitCcyKey ,
									dExcessOf ,
									dExposureT ,
									dExposureS ,
									dExposureW ,
									dDeductible,
									TypeOfLimitBasisCode
						   FROM     ( SELECT    PS.sSectionReference ,
												PS.lOriginalPolicySectionKey ,
												PSL.lPolicySectionKey ,
												PSL.dLimit ,
												PSL.dLimitROE ,
												PSL.dSLExcessROE,
												lSLLimitCcyKey ,
												PSL.dExcessOf ,
												PSL.dExposureT ,
												PSL.dExposureS ,
												PSL.dExposureW ,
												PSL.dDeductible ,
												'RPL' AS TypeOfLimitBasisCode,
												ROW_NUMBER() OVER ( PARTITION BY PSL.lPolicySectionKey ORDER BY PSL.dLimit / isnull(psl.dlimitroe,1) DESC ) AS RowNum
									  FROM      SRC_LLoyds_DB.dbo.PolicySectionLimit PSL
												INNER JOIN SRC_LLoyds_DB.dbo.PolicySection PS ON PS.lPolicySectionKey = PSL.lPolicySectionKey--on Policy Section
												JOIN SRC_LLoyds_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey--on Policy Activity
												JOIN SRC_LLoyds_DB.dbo.Policy PO ON lActivePolicyActivityKey = PA.lPolicyActivityKey--get only active Policy Activit
									  WHERE     NOT EXISTS ( SELECT 1
															 FROM   SRC_LLoyds_DB.dbo.PolicySectionLimit PSL1
																	INNER JOIN SRC_LLOYDS_DB.dbo.Typeoflimitbasis TOL1 ON PSL1.lSLTypeOfLimitBasisKey = TOL1.lTypeOfLimitBasisKey--on limit basis
															 WHERE  PSL.lPolicySectionKey = PSL1.lPolicySectionKey--on Policy section
																	AND TOL1.scode IN ('RPL') --Reporting Policy Limit
								)
												AND bIncludeinMaxExposure = -1---get limit where the expousure key is true for now it is set for RPL only
			                          
									) v
						   WHERE    RowNum = 1---get the highest limit amount
			               
						 )
			/***********************************************************************
			Insert into SRC_LLOYDS_DB.lkp.LOOKUP_OPENBOX_LIMITS
			from CTE
			************************************************************************/
			
			INSERT  INTO SRC_LLOYDS_DB.lkp.LOOKUP_OPENBOX_LIMITS
					( SectionReference ,
					  lOriginalPolicySectionKey ,
					  lPolicySectionKey ,
					  dlimit ,
					  dlimitROE ,
					  dSLExcessROE,
					  lSLLimitCcyKey ,
					  dExcessOf ,
					  dExposureT ,
					  dExposureS ,
					  dExposureW ,
					  dDeductible,
					  TypeOfLimitBasisCode
					)
					SELECT  sSectionReference ,
							lOriginalPolicySectionKey ,
							lPolicySectionKey ,
							dlimit ,
							isnull(dlimitROE,0) ,
							dSLExcessROE,
							lSLLimitCcyKey ,
							dExcessOf ,
							dExposureT ,
							dExposureS ,
							dExposureW ,
							dDeductible,
							TypeOfLimitBasisCode
					FROM    CTE_PolicySectionLimits---get information from the CTE

			
			/* End of Logic */
			
						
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
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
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



