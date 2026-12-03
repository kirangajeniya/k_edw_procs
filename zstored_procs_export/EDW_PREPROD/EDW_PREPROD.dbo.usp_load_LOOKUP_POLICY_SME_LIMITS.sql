-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_SME_LIMITS


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_SME_LIMITS
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_SME_LIMITS
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_SME_LIMITS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
	**		01/15/2021	Tom Pickrell	Performance tune 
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

		SELECT  
			(CASE WHEN LEN(SME.SME_SUBID) < 6 THEN REPLICATE('0', 6 - LEN(SME.SME_SUBID)) + SME.SME_SUBID ELSE SME.SME_SUBID END) AS SUBID,
			(CASE WHEN CDC.SUBPOLICYNO IS NULL THEN 
					(CASE WHEN LEN(SME.SME_SUBID) < 6 
							THEN REPLICATE('0', 6 - LEN(SME.SME_SUBID)) + CAST(SME.SME_SUBID AS VARCHAR(75)) ELSE CAST(SME.SME_SUBID AS VARCHAR(75)) END)
							ELSE CDC.SUBPOLICYNO END + '/' + 
					(CASE WHEN LEN(SME.SME_SUBID) < 6 THEN REPLICATE('0', 6 - LEN(SME.SME_SUBID)) + CAST(SME.SME_SUBID AS VARCHAR(75)) ELSE CAST(SME.SME_SUBID AS VARCHAR(75)) END)
				) AS POLNBR,

			CONVERT(DECIMAL, ISNULL(REPLACE(SME.ATTACHMENT, ',', ''), 0)) AS ATTACHMENT,
			CONVERT(DECIMAL, ISNULL(REPLACE(SME.LIMIT, ',', ''), 0)) AS LIMIT,
			ISNULL(SME.TYPE_OF_LIMIT, '') AS TYPE_OF_LIMIT,
			(CASE WHEN SME.TYPE_OF_LIMIT = 'ANY ONE CLAIM' THEN CONVERT(DECIMAL, ISNULL(REPLACE(SME.LIMIT, ',', ''), 0)) ELSE '0' END) AS OCC_LIMIT,
			(CASE WHEN SME.TYPE_OF_LIMIT = 'ANY ONE CLAIM' THEN CONVERT(DECIMAL, ISNULL(REPLACE(SME.ATTACHMENT, ',', ''), 0)) ELSE '0' END) AS OCC_ATTACHMENT,
			(CASE WHEN SME.TYPE_OF_LIMIT = 'AGGREGATE' THEN CONVERT(DECIMAL, ISNULL(REPLACE(SME.LIMIT, ',', ''), 0)) ELSE '0' END) AS AGG_LIMIT,
			(CASE WHEN SME.TYPE_OF_LIMIT = 'AGGREGATE' THEN CONVERT(DECIMAL, ISNULL(REPLACE(SME.ATTACHMENT, ',', ''), 0)) ELSE '0' END) AS AGG_ATTACHMENT,
			CONVERT(DECIMAL, ISNULL(REPLACE(SME.RETENTION, ',', ''), 0)) AS RETENTION,
			CONVERT(DECIMAL, ISNULL(REPLACE(SME.MINIMUM_RETENTION, ',', ''), 0)) AS MINIMUM_RETENTION,
			CDC.SUBPOLICYNO,
			MPD.ASSRD_LEGAL_NM AS INSURED,
			MPD.PLCY_REC_TYPE_NAME,
			SME.CLASS_OF_BUSSINESS AS CLASS_OF_BUSINESS,
			(CASE WHEN SME.POLICY_CURRENCY = 'POUND STERLING (GBP)' THEN 'GBP' ELSE SME.POLICY_CURRENCY END) AS POLICY_CURRENCY,
			SME.POLICY_EXCHANGE_RATE,
			MPD.PLCY_NBR AS EDW_PLCY_NBR

			-- New Columns Added: 05/19/2015

			, SME.[TIMESTAMP]                        AS	TIMESTAMP 
			, SME.[STRUCTURE]                        AS	STRUCTURE 
			, SME.[JURISDICTION_LIMITS]              AS	JURISDICTION_LIMITS 
			, SME.[GEOGRAPHICAL_LIMITS]              AS	GEOGRAPHICAL_LIMITS 
			, SME.[DEFENCE_TYPE]                     AS	DEFENCE_TYPE 
			, SME.[QUOTA_SHARE]                      AS	QUOTA_SHARE 
			, SME.[PART_OF_LAYER]                    AS	PART_OF_LAYER 
			, SME.[ASBESTOS]                         AS     ASBESTOS 
			, SME.[COURT_ATTENDANCE_COMPENSATION]    AS	COURT_ATTENDANCE_COMPENSATION 
			, SME.[MOULD]                            AS	MOULD 
			, SME.[POLLUTION]                        AS	POLLUTION 
			, SME.[CRIMINAL_PROCEEDINGS]             AS	CRIMINAL_PROCEEDINGS 
			, SME.[CONSTRUCTION_DESIGN_MANAGEMENT]   AS	CONSTRUCTION_DESIGN_MANAGEMENT 
			, SME.[LOSS_OF_DOCS]                     AS	LOSS_OF_DOCS 
			, SME.[YEAR_OF_ESTABLISHMENT]            AS	YEAR_OF_ESTABLISHMENT 
			, SME.[ANY_ADDITIONAL_RETENTION]         AS	ANY_ADDITIONAL_RETENTION 
			, SME.[CONT_ACCOUNT_TEN_PERC_FEE_INC]    AS	CONT_ACCOUNT_TEN_PERC_FEE_INC 
			, SME.[NUM_ADDITIONAL_RETENTION]         AS	NUM_ADDITIONAL_RETENTION 
			, SME.[PERC_OF_TOT_FEE_INCOME]           AS	PERC_OF_TOT_FEE_INCOME 
			, SME.[NUM_OF_YEARS_CLAIM_FREE]          AS	NUM_OF_YEARS_CLAIM_FREE 
			, SME.[PRIN_YEAR_OF_EXPERIENCE]          AS	PRIN_YEAR_OF_EXPERIENCE 
			, SME.[TOT_GR_FEE_INC_AVERAGE]           AS	TOT_GR_FEE_INC_AVERAGE 
			, SME.[USE_OF_AVERAGE_FEE]               AS	USE_OF_AVERAGE_FEE 
			, SME.[TOT_GR_FEE_INC_TWO_YEAR_PRIOR]    AS	TOT_GR_FEE_INC_TWO_YEAR_PRIOR 
			, SME.[TOT_GR_FEE_INC_LAST_COMP_YEAR]    AS	TOT_GR_FEE_INC_LAST_COMP_YEAR 
			, SME.[TURNOVER_FEE_CURRENT_YEAR]        AS	TURNOVER_FEE_CURRENT_YEAR 
			, SME.[TURNOVER_FEE_CURRENT_YEAR_UK]     AS	TURNOVER_FEE_CURRENT_YEAR_UK 
			, SME.[TURNOVER_FEE_CURRENT_YEAR_USA]    AS	TURNOVER_FEE_CURRENT_YEAR_USA 
			, SME.[TURNOVER_FEE_CURRENT_YEAR_OTH]    AS	TURNOVER_FEE_CURRENT_YEAR_OTH 
			, SME.[FEE_NEXT_12_MONTH]                AS	FEE_NEXT_12_MONTH 
			, SME.[FEE_NEXT_12_MONTH_UK]             AS	FEE_NEXT_12_MONTH_UK 
			, SME.[FEE_NEXT_12_MONTH_USA]            AS	FEE_NEXT_12_MONTH_USA 
			, SME.[FEE_NEXT_12_MONTH_OTHER]          AS	FEE_NEXT_12_MONTH_OTHER 
			, SME.[TOT_GR_FEE_INC_CURRENT_YEAR]      AS	TOT_GR_FEE_INC_CURRENT_YEAR 
			, SME.[PARTNER_DIRECTOR_CLAIMS]          AS	PARTNER_DIRECTOR_CLAIMS 
			, SME.[FRAUD_DISHONESTY_MALICE]          AS	FRAUD_DISHONESTY_MALICE 
			, SME.[PROPOSER_DIRECTOR_PARTNER]        AS	PROPOSER_DIRECTOR_PARTNER 
			, SME.[AFTER_FULL_INC_DIREC_PARTNER]     AS	AFTER_FULL_INC_DIREC_PARTNER 
			, SME.[PROPOSER_PROFES_ASSOC_INSTITUT]   AS	PROPOSER_PROFES_ASSOC_INSTITUT
			, SME.[PROPOSER_PROFES_INSTIT_DETAIL]    AS	PROPOSER_PROFES_INSTIT_DETAIL 
			, SME.[PROPOSER_BIZ_PART_TIME_OCCUP]     AS	PROPOSER_BIZ_PART_TIME_OCCUP 
			, SME.[PROPOSER_ENGINER_CONSULT_USE]     AS	PROPOSER_ENGINER_CONSULT_USE 
			, SME.[SUB_CONTRACTORS_PERCENT_PAY]      AS	SUB_CONTRACTORS_PERCENT_PAY  
			, SME.[PROPOSER_10_YEAR_NAME_CHANGE]     AS	PROPOSER_10_YEAR_NAME_CHANGE 
			, SME.[PRINCIPAL_PERSONAL_BUNKRUPT]      AS	PRINCIPAL_PERSONAL_BUNKRUPT    
			, SME.[DETAIL_PR_10_YEAR_NAME_CHANGE]    AS	DETAIL_PR_10_YEAR_NAME_CHANGE  
			, SME.[PRINCIPAL_PERSONAL_BUNK_DETAIL]   AS	PRINCIPAL_PERSONAL_BUNK_DETAIL 
			, SME.[ENGINER_CONSUL_OWN_INSURANCE]     AS	ENGINER_CONSUL_OWN_INSURANCE   
			, SME.[PROPOSER_12_MOTH_MATER_CHANGE]    AS	PROPOSER_12_MOTH_MATER_CHANGE  
			, SME.[PROPOSER_FINAN_INTER_BIZ]         AS	PROPOSER_FINAN_INTER_BIZ       
			, SME.[APPLICANT_REFUSE_CANCEL_INSUR]    AS	APPLICANT_REFUSE_CANCEL_INSUR  
			, SME.[ENGINER_OWN_INSURANCE_LIMITS]     AS	ENGINER_OWN_INSURANCE_LIMITS   
			, SME.[CLASS_OF_BUSSINESS]               AS	CLASS_OF_BUSSINESS             
			, SME.[TOTAL_FEES]                       AS	TOTAL_FEES 
			, SME.[ENTER_FEES_AS]                    AS	ENTER_FEES_AS 
			, SME.[TOTAL_PROFF_FEES]                 AS	TOTAL_PROFF_FEES 
			, SME.[TOTAL_CLIENT_TYPE]                AS	TOTAL_CLIENT_TYPE 
			, SME.[TOTAL_CLIENT_TYPE_ADJUST]         AS	TOTAL_CLIENT_TYPE_ADJUST 
			, SME.[POL_EFFECTIVE_DATE]               AS	POL_EFFECTIVE_DATE 
			, SME.[POL_EXPIRATION_DATE]              AS	POL_EXPIRATION_DATE 
			, SME.[ONE_YEAR_POLICY]                  AS	ONE_YEAR_POLICY 
			, SME.[RETRO_DATE_OPTIONS]               AS	RETRO_DATE_OPTIONS 
			, SME.[RETRO_DATE]                       AS	RETRO_DATE 
			, SME.[NUM_ADDITIONAL_LOCATION]          AS	NUM_ADDITIONAL_LOCATION 
			, SME.[ANY_ADDITIONAL_LOCATION]          AS	ANY_ADDITIONAL_LOCATION 
			, SME.[EXPIRING_E_O]                     AS	EXPIRING_E_O 
			, SME.[EXPIR_PER_CLAIM_LIM]              AS	EXPIR_PER_CLAIM_LIM 
			, SME.[TOTAL_PREMIUM]                    AS	TOTAL_PREMIUM 
			, SME.[POLICY_STATE_TAX]                 AS	POLICY_STATE_TAX 
			, SME.[EXPIR_PER_CLAIM_RETENTION]        AS	EXPIR_PER_CLAIM_RETENTION 

	INTO  #LOOKUP_POLICY_SME_LIMITS
	FROM  [AW_SRC].[darwin].[DW_POLICY_SME] AS SME
		INNER JOIN SRC_DRW_DB.DBO.V_EDW_SUBMISSION_FULL_WITH_CDC AS CDC
			ON CDC.SUBID  COLLATE SQL_Latin1_General_CP1_CI_AS   =  SME.SME_SUBID    
		INNER JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT AS MPD
		ON MPD.PLCY_NBR  COLLATE Latin1_General_CI_AI = 
			CASE WHEN CDC.SUBPOLICYNO IS NULL THEN 
				(CASE WHEN LEN(SME.SME_SUBID) < 6 
							THEN REPLICATE('0', 6 - LEN(SME.SME_SUBID)) + CAST(SME.SME_SUBID AS VARCHAR(75)) ELSE CAST(SME.SME_SUBID AS VARCHAR(75)) END  )
							ELSE CDC.SUBPOLICYNO END + '/' + 
									(CASE WHEN LEN(SME.SME_SUBID) < 6 THEN REPLICATE('0', 6 - LEN(SME.SME_SUBID)) + CAST(SME.SME_SUBID AS VARCHAR(75)) ELSE CAST(SME.SME_SUBID AS VARCHAR(75)) END) 

	WHERE MPD.PLCY_REC_TYPE_NAME = 'POLICY';  -- LOOKUP_POLICY_SME_LIMITS 

	TRUNCATE TABLE EDW_PREPROD.DBO.LOOKUP_POLICY_SME_LIMITS;
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_POLICY_SME_LIMITS]
			(
				[subid]
				,[polnbr]
				,[ATTACHMENT]
				,[LIMIT]
				,[TYPE_OF_LIMIT]
				,[OCC_LIMIT]
				,[OCC_ATTACHMENT]
				,[AGG_LIMIT]
				,[AGG_ATTACHMENT]
				,[RETENTION]
				,[MINIMUM_RETENTION]
				,[SUBPOLICYNO]
				,[Insured]
				,[PLCY_REC_TYPE_NAME]
				,[CLASS_OF_BUSINESS]
				,[POLICY_CURRENCY]
				,[POLICY_EXCHANGE_RATE]
				,[EDW_PLCY_NBR]
				,[TIMESTAMP]
				,[STRUCTURE]
				,[JURISDICTION_LIMITS]
				,[GEOGRAPHICAL_LIMITS]
				,[DEFENCE_TYPE]
				,[QUOTA_SHARE]
				,[PART_OF_LAYER]
				,[ASBESTOS]
				,[COURT_ATTENDANCE_COMPENSATION]
				,[MOULD]
				,[POLLUTION]
				,[CRIMINAL_PROCEEDINGS]
				,[CONSTRUCTION_DESIGN_MANAGEMENT]
				,[LOSS_OF_DOCS]
				,[YEAR_OF_ESTABLISHMENT]
				,[ANY_ADDITIONAL_RETENTION]
				,[CONT_ACCOUNT_TEN_PERC_FEE_INC]
				,[NUM_ADDITIONAL_RETENTION]
				,[PERC_OF_TOT_FEE_INCOME]
				,[NUM_OF_YEARS_CLAIM_FREE]
				,[PRIN_YEAR_OF_EXPERIENCE]
				,[TOT_GR_FEE_INC_AVERAGE]
				,[USE_OF_AVERAGE_FEE]
				,[TOT_GR_FEE_INC_TWO_YEAR_PRIOR]
				,[TOT_GR_FEE_INC_LAST_COMP_YEAR]
				,[TURNOVER_FEE_CURRENT_YEAR]
				,[TURNOVER_FEE_CURRENT_YEAR_UK]
				,[TURNOVER_FEE_CURRENT_YEAR_USA]
				,[TURNOVER_FEE_CURRENT_YEAR_OTH]
				,[FEE_NEXT_12_MONTH]
				,[FEE_NEXT_12_MONTH_UK]
				,[FEE_NEXT_12_MONTH_USA]
				,[FEE_NEXT_12_MONTH_OTHER]
				,[TOT_GR_FEE_INC_CURRENT_YEAR]
				,[PARTNER_DIRECTOR_CLAIMS]
				,[FRAUD_DISHONESTY_MALICE]
				,[PROPOSER_DIRECTOR_PARTNER]
				,[AFTER_FULL_INC_DIREC_PARTNER]
				,[PROPOSER_PROFES_ASSOC_INSTITUT]
				,[PROPOSER_PROFES_INSTIT_DETAIL]
				,[PROPOSER_BIZ_PART_TIME_OCCUP]
				,[PROPOSER_ENGINER_CONSULT_USE]
				,[SUB_CONTRACTORS_PERCENT_PAY]
				,[PROPOSER_10_YEAR_NAME_CHANGE]
				,[PRINCIPAL_PERSONAL_BUNKRUPT]
				,[DETAIL_PR_10_YEAR_NAME_CHANGE]
				,[PRINCIPAL_PERSONAL_BUNK_DETAIL]
				,[ENGINER_CONSUL_OWN_INSURANCE]
				,[PROPOSER_12_MOTH_MATER_CHANGE]
				,[PROPOSER_FINAN_INTER_BIZ]
				,[APPLICANT_REFUSE_CANCEL_INSUR]
				,[ENGINER_OWN_INSURANCE_LIMITS]
				,[CLASS_OF_BUSSINESS]
				,[TOTAL_FEES]
				,[ENTER_FEES_AS]
				,[TOTAL_PROFF_FEES]
				,[TOTAL_CLIENT_TYPE]
				,[TOTAL_CLIENT_TYPE_ADJUST]
				,[POL_EFFECTIVE_DATE]
				,[POL_EXPIRATION_DATE]
				,[ONE_YEAR_POLICY]
				,[RETRO_DATE_OPTIONS]
				,[RETRO_DATE]
				,[NUM_ADDITIONAL_LOCATION]
				,[ANY_ADDITIONAL_LOCATION]
				,[EXPIRING_E_O]
				,[EXPIR_PER_CLAIM_LIM]
				,[TOTAL_PREMIUM]
				,[POLICY_STATE_TAX]
				,[EXPIR_PER_CLAIM_RETENTION]
		)	
		SELECT DISTINCT * from #LOOKUP_POLICY_SME_LIMITS
                        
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

