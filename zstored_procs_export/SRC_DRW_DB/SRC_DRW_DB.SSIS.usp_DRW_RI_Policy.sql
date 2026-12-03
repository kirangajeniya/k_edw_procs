-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RI_Policy


CREATE PROCEDURE SSIS.usp_DRW_RI_Policy
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RI_Policy
	**		Desc:	add description here



			07/24/2009		rmotiani
			10/13/2009:		rmotiani	added OR IS NULL condition to date updates
			11/27/2012:		TP			Update proc for subid >= 1000000
			1/2/13			rmm			template
			1/30/13			tap			performance tune

	**
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_POLICY_RI

			INSERT INTO EDW_Staging.dbo.MAP_DRW_POLICY_RI
			select distinct
			[PolicyCode]					= 'DRI_' + replicate('0',6-len(RI.TREATY_ID)) + RI.TREATY_ID + '_' + RI.LAYER_NUM ,
			[PolicyName]					= RI.TREATYNAME,
			[PolicyEndorsementNumber]		= '000',
			[MasterEndorsementStartDate]	= case when month(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),month(RI.TREATYEFFDATE)) + '/' + case when day(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),day(RI.TREATYEFFDATE)) + '/' + convert(varchar(4),year(RI.TREATYEFFDATE))  ,
			[MasterEndorsementEndDate]		= case when month(RI.TREATYEXPDATE) < 10 then '0' else '' end + convert(varchar(2),month(RI.TREATYEXPDATE)) + '/' + case when day(RI.TREATYEXPDATE) < 10 then '0' else '' end + convert(varchar(2),day(RI.TREATYEXPDATE)) + '/' + convert(varchar(4),year(RI.TREATYEXPDATE))  ,
			[Kalido_TransactionDateTime]	= case when month(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),month(RI.TREATYEFFDATE)) + '/' + case when day(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),day(RI.TREATYEFFDATE)) + '/' + convert(varchar(4),year(RI.TREATYEFFDATE))  ,
			[PolicyReferenceID]				= RI.TREATYLAYERDESC,  --INSRD_CD collate database_default + '_' + replicate('0',6-len(RI.TREATY_ID)) + RI.TREATY_ID ,
			[PolicyRenewalOf]				= 'NewPolicy',
			[LastUpdatedDate]				= GETDATE(),
			[AWAC_Percent_Share]			= '.0000000',
			[Commission_Percent]			= '0.0000000',
			[ReasonCode]					= '-9999',	-- TBD		
			[CancellationTermsCode]			= '-9999',
			[ProductCode]					= CASE WHEN TREATY_TYPE='Facultative' THEN 'RFP' ELSE 'RI' END,
			[PolicyTermCode]				= CAST(datediff(month,RI.TREATYEFFDATE,RI.TREATYEXPDATE) as VARCHAR(20)),
			[PolicyFormCode]				= '-9999',
			[BranchCode]					= 'FARMGTN', -- tbd
			[PolicyCoverageTypeCode]		= 'QSH', --case when RI.FINTREATY LIKE ('%XOL%') THEN 'LOD' WHEN RI.TREATY_TYPE='Facultative' THEN 'FAP' ELSE 'QSH' end,
			[InwardOutwardCode]				= '2', -- outwards
			[PolicyTypeCode]				= CASE WHEN RI.TREATY_TYPE='Facultative' THEN 'FAP' ELSE 'TTY' END, 
			[NewRenewalCode]				= '-9999',
			[InstallmentFrequencyCode]		= '01', -- single
			[PolicyStatusCode]				= '-9999',
			[PolicyRecordTypeCode]			= '1', -- 1=policy, 2=quote
			[CountryOfOriginCode]			= 'USA',
			[NoOfInstallmentsCode]			= '-9999',
			[Employee_UnderwriterCode]		= '-9999',
			[Employee_UACode]				= '-9999',
			[BrokerContact_BrokerCode]		= '-9999',
			[BrokerContact_OrigBrokerCode]	= '-9999',
			[Company_BrokerCode]			= REINSBROKERID_EDW,
			[Company_InsuredCode]			= '-9999',--INSRD_CD,		
			[Company_AssuredCode]			= '-9999',		--change ??
			[Company_ReAssuredCode]			= '-9999',
			[Company_RSCBrokerCode]			= '-9999',
			[Company_OriginatingBrokerCode]	= '-9999',
			[CompanyCaptiveCode]			= '-9999',
			[LOBCode]						= NULL, ---- seee LineOfBusinessCode below
			[PolicyInceptionDate]			= case when month(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),month(RI.TREATYEFFDATE)) + '/' + case when day(RI.TREATYEFFDATE) < 10 then '0' else '' end + convert(varchar(2),day(RI.TREATYEFFDATE)) + '/' + convert(varchar(4),year(RI.TREATYEFFDATE))  ,
			[PolicyExpiryDate]				= case when month(RI.TREATYEXPDATE) < 10 then '0' else '' end + convert(varchar(2),month(RI.TREATYEXPDATE)) + '/' + case when day(RI.TREATYEXPDATE) < 10 then '0' else '' end + convert(varchar(2),day(RI.TREATYEXPDATE)) + '/' + convert(varchar(4),year(RI.TREATYEXPDATE))  , 
			[PolicyWrittenDate]				= '01/01/1900',
			[UnderwritingYear]				= year(RI.TREATYEFFDATE),
			[PolicyInternalStatusCode]		= '1', -- current
			[PLCY_RENEW_BUS_CD]				= '-9999',
			[PLCY_ASSMD_DIRECT_CD]			= '-9999', -- direct (if sub_reinsusrnace = Y then assumed else direct)
			[DEPT_CD]						= '-9999',
			[SKELETON_CD]					= '0', -- not skeleton
			[AUTH_CD]						= '1', -- 1=auth(policy), 2=unauth(quote),
			[DateRecieved]					= '01/01/1900',
			[BoundDate]						= '01/01/1900',
			[DateQuoted]					= '01/01/1900',
			[PendingLitDate]				= '01/01/1900',	
			[LineOfBusinessCode]			= '-9999' , -- check
			[PUCCode]						= '-9999',
			[SectionCode]					= '-9999',
			[FET_Percent]					= null,
			[Other_Percent]					= null,
			[Tax_Percent]					= null,
			[Comm_Percent]					= '0.0000000' ,
			[RSC_Comm_Percent]				= null,
			[RI_Override_Percent]			= null,
			[IPT_Tax_Flat_Amount]			= null,
			[HQ_State]						= '-9999',
			[HQ_Country]					= '-9999',
			[HQ_Region]						= '-9999',
			[LossAdjusterCode]				= '-9999',
			[AdmittedFlag]					= 'Uncoded',
			[ICP]							= case when CONVERT(DATETIME,RI.TREATYEFFDATE) >= '10/20/2008' then '0.7' else '0' end,
			[ICP_FLAG]						= case when CONVERT(DATETIME,RI.TREATYEFFDATE) >= '01/01/2008' then 'Gross' else 'Net' end,
			[USBusType]						= 'Uncoded',
			[USBusTypeFlag]					= '-9999',
			[CountType]						= null,
			[CountAmount]					= null,
			[ADRLevel]						= null,
			[PGM_RevenuePerPolicy]			= null,
			[PGM_PrimaryClass]				= null,	
			[PGM_SecondaryClass]			= null,
			[PolicySource]					= 'DRAGON',
			[PolicySubProduct]				= '-9999',
			[DRPrimaryExcess]				= 'Uncoded',
			[DRPublicFlag]					= 'Uncoded',
			[DRReinsuranceOnly]				= 'Uncoded',
			[DRSubDefenseIVO]				= 'Uncoded',
			[DRSource]						= 'Uncoded',
			[DRSubprogram]					= 'Uncoded',
			[DRTypeOfOrg]					= NULL,
			[DRTypeOfOrgID]					= NULL,
			[DRSideADIC]					= 'Uncoded',
			[DRASPN]						= 'Uncoded',
			[DRCoreCraft]					= 'Uncoded',
			[DRGoalGroup]					= 'Uncoded',
			[DRPlanGroup] 					= 'Uncoded',
			[DRLineOfBusiness] 				= 'Uncoded',
			[DRLeadGroup]					= 'Uncoded',
			[DRStatusComments]				= NULL,
			[DRSubmissionID]				= NULL,
			PGM_ProgramManager				= NULL,
			[DRPolicyNumber]				= CAST(RI.TREATY_ID as VARCHAR(20)) + '_' + RI.LAYER_NUM 
			FROM 
				SRC_DRW_DB.dbo.V_EDW_RI_TREATY RI
			-- CLEANUP

			update EDW_Staging.dbo.MAP_DRW_POLICY_RI
			set policyinceptiondate = '01/01/1900'
			where PolicyInceptionDate = '//' OR PolicyInceptionDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY_RI
			set policyexpirydate = '01/01/1900'
			where policyexpirydate = '//' OR policyexpirydate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY_RI
			set PolicyWrittenDate = '01/01/1900'
			where PolicyWrittenDate = '//' OR PolicyWrittenDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY_RI
			set BoundDate = '01/01/1900'
			where BoundDate = '//' OR BoundDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY_RI
			set MasterEndorsementStartDate = '01/01/1900'
			where MasterEndorsementStartDate = '//' OR MasterEndorsementStartDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY_RI
			set MasterEndorsementEndDate = '01/01/1900'
			where MasterEndorsementEndDate = '//' OR MasterEndorsementEndDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY_RI
			set Kalido_TransactionDateTime = '01/01/1900'
			where Kalido_TransactionDateTime = '//' OR Kalido_TransactionDateTime IS NULL

			UPDATE EDW_Staging.dbo.MAP_DRW_POLICY_RI
			SET	PolicyTermCode='-9999' 
			WHERE PolicyTermCode IS NULL

			UPDATE EDW_Staging.dbo.MAP_DRW_POLICY_RI
			SET	HQ_Region='-9999' 
			WHERE HQ_Region IS NULL

			UPDATE EDW_Staging.dbo.MAP_DRW_POLICY_RI
			SET HQ_Country='-9999' 
			WHERE HQ_Country IS NULL

			UPDATE EDW_Staging.dbo.MAP_DRW_POLICY_RI
			SET HQ_State='-9999' 
			WHERE HQ_State IS NULL

			TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_POLICY_DRW_RI

			INSERT INTO EDW_Staging.dbo.STG_CBE_POLICY_DRW_RI
			SELECT * from EDW_Staging.dbo.MAP_DRW_POLICY_RI

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

