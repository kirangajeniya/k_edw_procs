-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_limits

	
CREATE PROCEDURE [SSIS].[usp_llyds_lookup_lloyds_limits]

AS



	/*****************************************************************************
	**		Name:	SSIS.usp_llyds_lookup_lloyds_limits
	**		Desc:	Populate table for Risk modelling report
	**		Tables:  
	**			dbo.tbl_lookup_lloyds_limits
	**	 			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		10/12/2011	Rohit Motiani	Initial Version
	**		10/17/2012	Paul Creedon	Added excess ccy and roe. Conformed proc to template.
	**
	**
	******************************************************************************/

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
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 


        TRUNCATE TABLE EDW_preprod.dbo.tbl_lookup_lloyds_limits


        INSERT  INTO EDW_PREPROD.dbo.tbl_lookup_lloyds_limits
                ( policy_number ,
                  section_reference ,
                  risk_location_country_code ,
                  risk_location_country_name ,
                  coverage_code ,
                  coverage_name ,
                  limit_basis_code ,
                  limit_basis_name ,
                  limit_currency_code ,
                  limit_exchange_rate ,
                  limit_amount ,
                  exposure_written ,
                  exposure_signed ,
                  exposure_reported ,
                  excess_basis_code ,
                  excess_basis_name ,
                  excess_amount ,
                  deductible_basis_code ,
                  deductible_basis_name ,
                  deductible_amount ,
                  section_entered_date ,
                  is_exposure_included ,
                  is_max_exposure_included,
				  excess_ccy,
				  excess_roe
                )
								SELECT  PO.sPolicyReference COLLATE Latin1_General_CI_AI AS policy_number ,
                                PS.ssectionreference COLLATE Latin1_General_CI_AI AS section_reference ,
                                COALESCE(ZC.sCountryCode,
                                                                NULLIF(ZCPS.sCountryCode, '-9999'),
                                                                ZCPARA.sCountryCode, ZCPAA.sCountryCode) AS risk_location_country_code ,
                                COALESCE(ZC.sCountry, NULLIF(ZCPS.sCountry, 'UNCODED'),
                                                                ZCPARA.sCountry, ZCPAA.sCountry) AS risk_location_country_name ,
                                ISNULL(TOC.sCode, '-9999') AS coverage_code ,
                                ISNULL(TOC.sCoverage, 'Uncoded') AS coverage_name ,
                                ISNULL(TLB.sCode, '-9999') AS limit_basis_code ,
                                ISNULL(TLB.sTypeOfLimitBasis, 'Uncoded') AS limit_basis_name ,
                                LC.SCCY AS limit_currency_code ,
                                PSL.dLimitROE AS limit_exchange_rate ,
                                ISNULL(PSL.dLimit, 0) AS limit_amount ,
                                ISNULL(PSL.dExposureW, 0) AS exposure_written , --LimitWritten
                                ISNULL(PSL.dExposureS, 0) AS exposure_signed ,
                                ISNULL(PSL.dExposureT, 0) AS exposure_reported ,
                                ISNULL(TEB.sCode, '-9999') AS excess_basis_code ,
                                ISNULL(TEB.sTypeOfLimitBasis, 'Uncoded') AS excess_basis_name ,
                                ISNULL(PSL.dExcessOf, 0) AS excess_amount , --ExcessOf
                                ISNULL(TOD.sCode, '-9999') AS deductible_basis_code ,
                                ISNULL(TOD.sTypeOfLimitBasis, 'Uncoded') AS deductible_basis_name ,
                                ISNULL(PSL.dDeductible, 0) AS deductible_amount ,
                                PS.dtEntered AS section_entered_date ,
                                CASE PSL.bExposureIncluded
                                  WHEN -1 THEN 1
                                  ELSE 0
                                END AS is_exposure_included ,
                                CASE PSL.bIncludeinMaxExposure
                                  WHEN -1 THEN 1
                                  ELSE 0
                                END AS is_max_exposure_included,
                                c.SCCY as excess_ccy,
                                PSL.dSLExcessROE as excess_roe
								FROM    SRC_LLOYDS_DB.dbo.PolicySectionLimit PSL
                                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.lPolicySectionKey = PSL.lPolicySectionKey--policy section key
                                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PS.lPolicyActivityKey = PA.lPolicyActivityKey
                                JOIN SRC_LLOYDS_DB.dbo.Policy PO ON PO.lActivePolicyActivityKey = PA.lPolicyActivityKey--active policy key
                                LEFT JOIN SRC_LLOYDS_DB.dbo.Currency LC ON PSL.lSLLimitCcyKey = LC.LCURRENCYKEY
                                LEFT JOIN SRC_LLOYDS_DB.dbo.Currency EC ON PS.lExcessCurrencyKey = EC.LcurrencyKey--currency key
                                LEFT JOIN SRC_LLoyds_DB.dbo.currency c on psl.lSLExcessCurrencyKey=c.LCURRENCYKEY
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfLimitBasis TLB ON PSL.lSLTypeOfLimitBasisKey = TLB.lTypeOfLimitBasisKey--limit basis
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfCoverage TOC ON PSL.lTypeOfCoverageKey = TOC.lTypeOfCoverageKey--coverage type
                                LEFT JOIN SRC_LLOYDS_DB.dbo.ZoneCountry ZC ON PSL.lCountryKey = ZC.lCountryKey--country
                                LEFT JOIN SRC_LLOYDS_DB.dbo.ZoneCountry ZCPS ON PS.lTypeOfGeographicAreaKey = ZCPS.lCountryKey--geo country
                                LEFT JOIN SRC_LLOYDS_DB.dbo.ZoneCountry ZCPARA ON PA.lDomicileofReassuredKey = ZCPARA.lCountryKey--domicile country
                                LEFT JOIN SRC_LLOYDS_DB.dbo.ZoneCountry ZCPAA ON PA.lDomicileofAssuredKey = ZCPAA.lCountryKey--assured country
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfLimitBasis TEB ON PSL.lSLTypeOfLimitBasisKey = TEB.lTypeOfLimitBasisKey--limit basis
                                LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfLimitBasis TOD ON PSL.lSLTypeOfDeductibleBasisKey = TOD.lTypeOfLimitBasisKey--deductible basis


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

        SET @v_user_message = 'Error: Loading tbl_staging_lookup_lloyds_genius between '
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


