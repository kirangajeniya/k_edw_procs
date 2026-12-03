-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_POLICY_SG


CREATE PROCEDURE [FGEN].[usp_load_policy_sg]
AS
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


    BEGIN TRY 

        BEGIN TRANSACTION; 

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'FGEN SINGAPORE';
        
        /*delete table before load*/
		DELETE  EDW_Staging.FGEN.Policy
        WHERE   source_key = @source_key;
		
		/*data set for policies calculated attributes*/
		WITH policy_attributes
		AS	(
			SELECT	h.IUWP1_POL_NO,
					MAX(CAST(dbo.IsNullOrBlank(pc.IUWP4_RT_U,0) AS NUMERIC(5,2))) AS COMM_RATE,
					MAX(pit.CLASS_CODE) AS CLASS_CODE,
					MIN(pe.IUWP1_ISS_DT) AS WRITTEN_DT,
					MIN(pe.IUWP1_ICP_DT) AS INCEPT_DT
			FROM	AW_SRC.FGEN_SG.IUMPL1H h
					LEFT JOIN AW_SRC.FGEN_SG.IUMPL4P pc ON pc.IUWP4_POL_NO = h.IUWP1_POL_NO 
														AND pc.IUWP4_POL_ENDT_NO = h.IUWP1_LAST_POL_ENDT_NO
														AND pc.IUWP4_COVG_CD = 'ZCOMM'
					LEFT JOIN AW_SRC.FGEN_SG.IUMPL1A pe ON pe.IUWP1_POL_NO = h.IUWP1_POL_NO AND pe.IUWP1_POL_ENDT_NO = '000'
					LEFT JOIN AW_SRC.FGEN_SG.IUMPL2I pit ON h.IUWP1_POL_NO = pit.IUWP2_POL_NO
			GROUP BY
					h.IUWP1_POL_NO
			)

		/*insert policy attributes as per latest endorsement*/
		INSERT INTO EDW_Staging.FGEN.Policy
		(
				   [PolicyCode]
				  ,[PolicyName]
				  ,[PolicyEndorsementNumber]
				  ,[MasterEndorsementStartDate]
				  ,[MasterEndorsementEndDate]
				  ,[Kalido_TransactionDateTime]
				  ,[PolicyReferenceID]
				  ,[PolicyRenewalOf]
				  ,[LastUpdatedDate]
				  ,[AWAC_Percent_Share]
				  ,[Commission_Percent]
				  ,[ReasonCode]
				  ,[CancellationTermsCode]
				  ,[ProductCode]
				  ,[PolicyTermCode]
				  ,[PolicyFormCode]
				  ,[BranchCode]
				  ,[PolicyCoverageTypeCode]
				  ,[InwardOutwardCode]
				  ,[PolicyTypeCode]
				  ,[NewRenewalCode]
				  ,[InstallmentFrequencyCode]
				  ,[PolicyStatusCode]
				  ,[PolicyRecordTypeCode]
				  ,[CountryOfOriginCode]
				  ,[NoOfInstallmentsCode]
				  ,[Employee_UnderwriterCode]
				  ,[Employee_UACode]
				  ,[BrokerContact_BrokerCode]
				  ,[BrokerContact_OrigBrokerCode]
				  ,[Company_BrokerCode]
				  ,[Company_InsuredCode]
				  ,[Company_AssuredCode]
				  ,[Company_ReAssuredCode]
				  ,[Company_RSCBrokerCode]
				  ,[Company_OriginatingBrokerCode]
				  ,[CompanyCaptiveCode]
				  ,[LOBCode]
				  ,[PolicyInceptionDate]
				  ,[PolicyExpiryDate]
				  ,[PolicyWrittenDate]
				  ,[UnderwritingYear]
				  ,[PolicyInternalStatusCode]
				  ,[PLCY_RENEW_BUS_CD]
				  ,[PLCY_ASSMD_DIRECT_CD]
				  ,[DEPT_CD]
				  ,[SKELETON_CD]
				  ,[AUTH_CD]
				  ,[DateRecieved]
				  ,[BoundDate]
				  ,[DateQuoted]
				  ,[PendingLitDate]
				  ,[LineOfBusinessCode]
				  ,[PUCCode]
				  ,[SectionCode]
				  ,[FET_Percent]
				  ,[Other_Percent]
				  ,[Tax_Percent]
				  ,[Comm_Percent]
				  ,[RSC_Comm_Percent]
				  ,[RI_Override_Percent]
				  ,[IPT_Tax_Flat_Amount]
				  ,[HQ_State]
				  ,[HQ_Country]
				  ,[HQ_Region]
				  ,[LossAdjusterCode]
				  ,[AdmittedFlag]
				  ,[ICP]
				  ,[ICP_FLAG]
				  ,[USBusType]
				  ,[USBusTypeFlag]
				  ,[CountType]
				  ,[CountAmount]
				  ,[ADRLevel]
				  ,[PGM_RevenuePerPolicy]
				  ,[PGM_PrimaryClass]
				  ,[PGM_SecondaryClass]
				  ,[PolicySource]
				  ,[PolicySubProduct]
				  ,[DRPrimaryExcess]
				  ,[DRPublicFlag]
				  ,[DRReinsuranceOnly]
				  ,[DRSubDefenseIVO]
				  ,[DRSource]
				  ,[DRSubprogram]
				  ,[DRTypeOfOrg]
				  ,[DRTypeOfOrgID]
				  ,[DRSideADIC]
				  ,[DRASPN]
				  ,[DRCoreCraft]
				  ,[DRGoalGroup]
				  ,[DRPlanGroup]
				  ,[DRLineOfBusiness]
				  ,[DRLeadGroup]
				  ,[DRStatusComments]
				  ,[DRSubmissionID]
				  ,[PGM_ProgramManager]
				  ,[AggregateDeductibleFlag]
				  ,[AggregateAmount]
				  ,[MaintenanceDeductible]
				  ,[NumLawyers]
				  ,[RenewalNotMatchExpiry]
				  ,[source_key]
				  ,[SIF_OIF]
				  ,[Quote_Flag]
				  ,[renewal_count]
			)
			SELECT	 ph.IUWP1_POL_NO					
					,CASE WHEN p.FULL_NAME IS NULL OR p.FULL_NAME = '' THEN 'Uncoded' ELSE p.FULL_NAME END  AS [PolicyName]
					,ph.IUWP1_LAST_POL_ENDT_NO
					,[FGEN].[convert_to_date] (pe.IUWP1_EFF_DT) AS [MasterEndorsementStartDate]
					,[FGEN].[convert_to_date] (pe.IUWP1_EXP_DT) AS [MasterEndorsementEndDate]
					,[FGEN].[convert_to_date] (pe.IUWP1_ENT_DT) AS [Kalido_TransactionDateTime]
					,ph.IUWP1_POL_NO AS [PolicyReferenceID]
					,pe.IUWP1_OLD_POL_NO AS [PolicyRenewalOf]
					,[FGEN].[convert_to_date] (pe.IUWP1_ENT_DT) AS LastUpdatedDate
					,pe.IUWP1_CES_X AS [AWAC_Percent_Share]
					,pa.COMM_RATE AS [Commission_Percent]
					,pe.IUWP1_ENDT_REAS AS [ReasonCode]
					,'-9999' AS [CancellationTermsCode]
					,pe.IUWP1_PRD_CD AS [ProductCode]
					,DATEDIFF (MONTH,[FGEN].[convert_to_date] (pe.IUWP1_ICP_DT),[FGEN].[convert_to_date] (pe.IUWP1_EXP_DT)) AS [PolicyTermCode]
					,'-9999' AS [PolicyFormCode]
					,CASE WHEN pe.IUWP1_BR_CD = 'SG' THEN 'SINGPO' WHEN pe.IUWP1_BR_CD = 'HK' THEN 'HNGKNG' ELSE pe.IUWP1_BR_CD END AS [BranchCode]
					,'OCC' AS [PolicyCoverageTypeCode]
					,1 AS [InwardOutwardCode]
					,ISNULL(lob.ProductGroupCode,'-9999') AS [PolicyTypeCode]
					--,SUBSTRING(ph.IUWP1_POL_NO,15,2) AS [NewRenewalCode]
					,CASE WHEN SUBSTRING(ph.IUWP1_POL_NO,15,2) = '00' THEN '1' ELSE '2' END AS [NewRenewalCode]	
					,pe.IUWP1_INSTL_MODE AS [InstallmentFrequencyCode]
					,sta.EDW_StatusCode AS [PolicyStatusCode]	
					--santosh - 26/7/2017 - policyrecordtype shouldn't be null
					,1 AS [PolicyRecordTypeCode]
					,pe.IUWP1_DOM AS [CountryOfOriginCode]
					,pe.IUWP1_NO_INST AS [NoOfInstallmentsCode]
					,pe.IUWP1_ENT_ID AS [Employee_UnderwriterCode]
					,pe.IUWP1_ENT_ID AS [Employee_UACode]
					,pe.IUWP1_ORACC_CD AS [BrokerContact_BrokerCode]
					,'-9999' AS [BrokerContact_OrigBrokerCode]
					,(CASE WHEN ISNULL(pe.IUWP1_ACC_CD,'') = '' THEN '-9999' ELSE 'FSG' + pe.IUWP1_ACC_CD END) AS [Company_BrokerCode]
					,'AWSP' AS [Company_InsuredCode]
					,(CASE WHEN ISNULL(pe.IUWP1_CLI_CD,'') = '' THEN '-9999' ELSE 'FSG' + pe.IUWP1_CLI_CD END) AS [Company_AssuredCode]
					,'-9999' AS [Company_ReAssuredCode]
					,'-9999' AS [Company_RSCBrokerCode]
					,'-9999' AS [Company_OriginatingBrokerCode]
					,'-9999' AS [CompanyCaptiveCode]
					,lob.EDWSectionCode AS [LOBCode]								
					,[FGEN].[convert_to_date] (pa.INCEPT_DT) AS [PolicyInceptionDate]
					,[FGEN].[convert_to_date] (pe.IUWP1_EXP_DT) AS [PolicyExpiryDate]
					,[FGEN].[convert_to_date] (pa.WRITTEN_DT) AS [PolicyWrittenDate]
					,ph.IUWP1_UWYR AS [UnderwritingYear]
					,CASE WHEN SUBSTRING(ph.IUWP1_POL_NO,15,2) = '00' THEN '1' ELSE '2' END AS [PolicyInternalStatusCode]
					--,SUBSTRING(ph.IUWP1_POL_NO,15,2) AS [PLCY_RENEW_BUS_CD]
					,CASE WHEN SUBSTRING(ph.IUWP1_POL_NO,15,2) = '00' THEN 'N' ELSE 'Y' END AS [PLCY_RENEW_BUS_CD]
					,'D' AS [PLCY_ASSMD_DIRECT_CD]
					,NULL AS [DEPT_CD]
					,NULL AS [SKELETON_CD]
					,'-9999' AS [AUTH_CD]

					,CAST('1900-01-01' AS DATE) AS [DateRecieved]
					,CAST('1900-01-01' AS DATE) AS [BoundDate]
					,CAST('1900-01-01' AS DATE) AS [DateQuoted]
					,CAST('1900-01-01' AS DATE) AS [PendingLitDate]
					,lob.EDWSectionCode AS [LineOfBusinessCode]
					,NULL AS [PUCCode]
					,NULL AS [SectionCode]
					,NULL AS [FET_Percent]
					,NULL AS [Other_Percent]
					,NULL AS [Tax_Percent]
					,NULL AS [Comm_Percent]
					,NULL AS [RSC_Comm_Percent]
					,NULL AS [RI_Override_Percent]
					,NULL AS [IPT_Tax_Flat_Amount]
					,'-9999' AS [HQ_State]
					,'-9999' AS [HQ_Country]
					,'-9999' AS [HQ_Region]
					,NULL AS [LossAdjusterCode]
					,'Uncoded' AS [AdmittedFlag]
					,0.85 AS [ICP]
					,'Uncoded' AS [ICP_FLAG]
					,'International' AS [USBusType]
					,'I' AS [USBusTypeFlag]
					,NULL AS [CountType]
					,NULL AS [CountAmount]
					,NULL AS [ADRLevel]
					,NULL AS [PGM_RevenuePerPolicy]
					,NULL AS [PGM_PrimaryClass]
					,NULL AS [PGM_SecondaryClass]
					,'FIRSTGEN' AS [PolicySource]
					,NULL AS [PolicySubProduct] 
					,NULL AS [DRPrimaryExcess]
					,NULL AS [DRPublicFlag]
					,NULL AS [DRReinsuranceOnly]
					,NULL AS [DRSubDefenseIVO]
					,NULL AS [DRSource]
					,NULL AS [DRSubprogram]
					,NULL AS [DRTypeOfOrg]
					,NULL AS [DRTypeOfOrgID]
					,NULL AS [DRSideADIC]
					,NULL AS [DRASPN]
					,NULL AS [DRCoreCraft]
					,NULL AS [DRGoalGroup]
					,NULL AS [DRPlanGroup]
					,NULL AS [DRLineOfBusiness]
					,NULL AS [DRLeadGroup]
					,NULL AS [DRStatusComments]
					,NULL AS [DRSubmissionID]
					,NULL AS [PGM_ProgramManager]
					,NULL AS [AggregateDeductibleFlag]
					,NULL AS [AggregateAmount]
					,NULL AS [MaintenanceDeductible]
					,NULL AS [NumLawyers]
					,NULL AS [RenewalNotMatchExpiry]
					,@source_key AS [source_key]
					,'SIF' AS [SIF_OIF]
					,0 AS [Quote_Flag]
					,CONVERT(TINYINT,RIGHT(pe.IUWP1_POL_NO,2)) AS renewal_count
FROM  
					AW_SRC.FGEN_SG.IUMPL1H ph	
					LEFT JOIN AW_SRC.FGEN_SG.IUMPL1A pe ON  pe.IUWP1_POL_NO = ph.IUWP1_POL_NO 
															AND pe.IUWP1_POL_ENDT_NO = ph.IUWP1_LAST_POL_ENDT_NO
					LEFT JOIN policy_attributes pa ON pa.IUWP1_POL_NO = ph.IUWP1_POL_NO
					LEFT JOIN DM_DataStandard.fgen.PolicyStatusMap sta ON sta.FGEN_EndorsementCode = pe.IUWP1_ENDT_REAS
					LEFT JOIN DM_DataStandard.fgen.map_fgen_lob lob ON lob.ClassCode = pa.CLASS_CODE AND lob.source_key = @source_key
					LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY AS p WITH (NOLOCK) ON pe.IUWP1_CLI_CD = p.PARTYID

		--Update policy Status for Renewed policies that have new endorsements--
		UPDATE  p
		SET		p.PolicyStatusCode = (CASE WHEN IUWP1_POL_ST != 'CN' THEN 'RD' ELSE 'CL' END	)
		FROM	EDW_Staging.FGEN.Policy p
				INNER JOIN AW_SRC.FGEN_SG.IUMPL1H src ON src.IUWP1_POL_NO = p.PolicyCode
		WHERE
				ISNULL(PolicyRenewalOf,'')!=''
				AND IUWP1_LAST_POL_ENDT_NO > '000' ;
		
		
		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	
