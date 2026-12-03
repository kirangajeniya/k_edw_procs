-- Database: EDW_Staging
-- Schema: vault
-- Procedure: usp_load_POLICY


CREATE  PROCEDURE [vault].[usp_load_POLICY] 
AS

   /*****************************************************************************
	**		Name:	VAULT.usp_load_Policy
	**		Desc:	Load Vault Policy Tables
	        Designer: Priyanka Yadav
	**      Modifier:
	**
	******************************************************************************/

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
        WHERE   source_name IN ('VAULT');
        
        /*delete table before load*/
		DELETE  EDW_Staging.VAULT.Policy
        WHERE   source_key = @source_key;
		
		/*insert policy attributes as per latest endorsement*/
		INSERT INTO EDW_Staging.VAULT.Policy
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
	  select  [PolicyCode]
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
 from (
 SELECT	 
            ROW_NUMBER() OVER ( PARTITION BY p.policynumber ORDER BY p.GenericTransactionID DESC ) AS is_current ,
             P.PolicyNumber AS [PolicyCode]				
			,CASE 
			      WHEN ISNULL(a.InsuredName,'')  = ''THEN 'Uncoded' 
				  ELSE a.InsuredName 
				  END  AS [PolicyName]
			,'000' AS PolicyEndorsementNumber
			,p.PolicyEffectiveDate AS [MasterEndorsementStartDate]
			,p.PolicyExpirationDate AS [MasterEndorsementEndDate]
			,COALESCE(p.LastUpdatedDate,p.Inserted_Date) AS [Kalido_TransactionDateTime] -- TBD
			,(P.PolicyNumber) AS [PolicyReferenceID]
			,NULL AS [PolicyRenewalOf]
			,COALESCE(p.LastUpdatedDate,p.Inserted_Date) AS LastUpdatedDate
			,'100.0000000'AS [AWAC_Percent_Share]
			,p.PrgmAdmCommissionPercentage AS [Commission_Percent]
			,'' AS [ReasonCode]
			,'-9999' AS [CancellationTermsCode]
			,lob.ProductCode AS [ProductCode]
			,DATEDIFF (MONTH,P.PolicyEffectiveDate,P.PolicyExpirationDate) AS [PolicyTermCode] --Policy Period
			,'-9999' AS [PolicyFormCode]
			,bch.branchcode AS [BranchCode] --To Be converted to code
			,'OCC' AS [PolicyCoverageTypeCode]
			,1 AS [InwardOutwardCode]
			,COALESCE(ProductGroupCode,'-9999') AS [PolicyTypeCode] --Example: CAS, PROP
			--,SUBSTRING(ph.IUWP1_POL_NO,15,2) AS [NewRenewalCode]
			,case 
	           when p.renewal_suffix IS NULL THEN '1'
	           ELSE '2'
	           END	NewRenewalCode
			--,CASE WHEN SUBSTRING(ph.IUWP1_POL_NO,15,2) = '00' THEN '1' ELSE '2' END AS [NewRenewalCode]	
			,p.BillingFrequency AS [InstallmentFrequencyCode] -- Ex: A- Annual, M- Monthly(waiting)
			,CASE WHEN PolicyStatus='Active' Then 'Booked' 
			     When PolicyStatus='Cancelled' Then 'Cancelled'
				 ELSE PolicyStatus 
				 END  [PolicyStatusCode]	--Ex: CL, CA (is it cancelled or Live status?)
			--santosh - 26/7/2017 - policyrecordtype shouldn't be null
			,1 AS [PolicyRecordTypeCode]
			,'USA' AS [CountryOfOriginCode]
			,'1' AS [NoOfInstallmentsCode] --defaulting 1 for annual
			,UPPER(LEFT(LTRIM(RTRIM(COALESCE(p.UnderwriterFirstName,''))), 2)
					+ LEFT(LTRIM(RTRIM(COALESCE(p.UnderwriterLastName,''))), 2)
					+ RIGHT(LTRIM(RTRIM(COALESCE(p.UnderwriterLastName,''))), 2)
					) AS [Employee_UnderwriterCode] -- Derived Based on [UnderwriterFirstName] [UnderwriterLastName]
			,UPPER(LEFT(LTRIM(RTRIM(COALESCE(p.UnderwriterFirstName,''))), 2)
					+ LEFT(LTRIM(RTRIM(COALESCE(p.UnderwriterLastName,''))), 2)
					+ RIGHT(LTRIM(RTRIM(COALESCE(p.UnderwriterLastName,''))), 2)
					)  AS [Employee_UACode] --Keeping it as missing code
			,REPLACE(P.producercontactid,'CDXFEntity_','') AS [BrokerContact_BrokerCode]
			,'-9999' AS [BrokerContact_OrigBrokerCode]
			,CASE WHEN ISNULL(pr.ProducerId,'') = '' THEN '-9999' ELSE 'VAULTB' + pr.ProducerId END AS [Company_BrokerCode]
			--,'AWAC' AS [Company_InsuredCode] --TBD
			,lk.Insurer_Cd AS [Company_InsuredCode] --TBD
			,(CASE WHEN ISNULL(a.InsuredId,'') = '' THEN '-9999' ELSE 'VAULTA' + a.InsuredID END)  AS [Company_AssuredCode]
			,'-9999' AS [Company_ReAssuredCode]
			,'-9999' AS [Company_RSCBrokerCode]
			,'-9999' AS [Company_OriginatingBrokerCode]
			,'-9999' AS [CompanyCaptiveCode]
			,lob.ProductCode AS [LOBCode]	 --lob.EDWSectionCode	--waiting						
			,p.PolicyEffectiveDate AS [PolicyInceptionDate]
			,p.PolicyExpirationDate AS [PolicyExpiryDate]
			,COALESCE(p.SubmissionEnteredDate,P.PolicyEffectiveDate) AS [PolicyWrittenDate] --TBD
			,YEAR(P.PolicyEffectiveDate) AS [UnderwritingYear]
			,'1'  AS [PolicyInternalStatusCode] --CASE WHEN SUBSTRING(ph.IUWP1_POL_NO,15,2) = '00' THEN '1' ELSE '2' END-waiting
			--,SUBSTRING(ph.IUWP1_POL_NO,15,2) AS [PLCY_RENEW_BUS_CD]
			,case 
	           when p.renewal_suffix IS NULL THEN 'N'
	           ELSE 'Y'
	           END [PLCY_RENEW_BUS_CD] --CASE WHEN SUBSTRING(ph.IUWP1_POL_NO,15,2) = '00' THEN 'N' ELSE 'Y' END
			,p.AssumedIndicator AS [PLCY_ASSMD_DIRECT_CD] --Should be A or D
			,lob.ProductCode AS [DEPT_CD]
			,NULL AS [SKELETON_CD]
			,'-9999' AS [AUTH_CD]
			,CAST(COALESCE(p.SubmissionEnteredDate,'1900-01-01') AS DATE) AS [DateRecieved]
			,CAST(COALESCE(p.PolicyEffectiveDate,'1900-01-01') AS DATE) AS [BoundDate]
			,CAST(COALESCE(p.SubmissionEnteredDate,'1900-01-01') AS DATE) AS [DateQuoted]
			,'' AS [PendingLitDate]
			,lob.ProductCode AS [LineOfBusinessCode] --lob.EDWSectionCode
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
			,CASE 
                  WHEN Admittedindicator='Admitted' THEN'Y'
                  ELSE 'N'
                  END [AdmittedFlag] 
			,1 AS [ICP]
			,'Uncoded' AS [ICP_FLAG]
			,'Specialty' AS [USBusType]
			,'S' AS [USBusTypeFlag]
			,NULL AS [CountType]
			,NULL AS [CountAmount]
			,NULL AS [ADRLevel]
			,NULL AS [PGM_RevenuePerPolicy]
			,NULL AS [PGM_PrimaryClass]
			,NULL AS [PGM_SecondaryClass]
			,'VAULT' AS [PolicySource]
			,NULL AS [PolicySubProduct] 
			,NULL AS [DRPrimaryExcess]
			,NULL AS [DRPublicFlag]
			,NULL AS [DRReinsuranceOnly]
			,NULL AS [DRSubDefenseIVO]
			,p.GD1 AS [DRSource]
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
			,COALESCE(12,-1) AS [source_key]
			,'' AS [SIF_OIF]
			,0 AS [Quote_Flag]
			--,CONVERT(TINYINT,RIGHT(pe.IUWP1_POL_NO,2)) AS renewal_count
			,NULL AS renewal_count
			FROM  
				AW_SRC.VAULT.Submission	p
			LEFT JOIN  
				AW_SRC.VAULT.Producer pr
			ON
				p.ProducerId = Pr.ProducerId AND p.GenericTransactionID =pr.GenericTransactionID
			LEFT JOIN  
				AW_SRC.VAULT.Account a
			ON
				p.InsuredId = a.InsuredID AND p.GenericTransactionID =A.GenericTransactionID
			  
			LEFT JOIN 
					(SELECT  	DISTINCT ProductName,ProductCode,ProductGroupCode FROM 
 DM_DataStandard.VAULT.MAP_VAULT_LOB)  lob 
			ON 
				LTRIM(RTRIM(lob.ProductName)) = p.ProductCode 

			LEFT JOIN 
			      EDW_STAGING.VAULT.Branch Bch
			   ON  
			  bch.branchname= CASE WHEN P.Branch='St Petersburg FL' THEN 'AWAC Miami' Else P.Branch END
			   INNER JOIN ( SELECT DISTINCT Commision_From ,Insurer_Cd,Commision_To
  FROM 
 [DM_DataStandard].Vault.Commision_Lookup )LK
				  ON P.IssuingCompany=LK.Commision_From AND P.IssuingCompany=Commision_To
            INNER JOIN AW_SRC.VAULT.TRANSACTIONS Trx 
	         on P.GenericTransactionID=Trx.GenericTransactionID
             WHERE  P.Row_Status='Processed' and p.Inserted_Date >GETDATE()-75
				 
				) Policy where is_current = 1


				

				

				

				--To do: Add Policy status code mapping

		/*

					 ON  pe.IUWP1_POL_NO = ph.IUWP1_POL_NO 
															AND pe.IUWP1_POL_ENDT_NO = ph.IUWP1_LAST_POL_ENDT_NO
					LEFT JOIN policy_attributes pa ON pa.IUWP1_POL_NO = ph.IUWP1_POL_NO
					LEFT JOIN DM_DataStandard.fgen.PolicyStatusMap sta ON sta.FGEN_EndorsementCode = pe.IUWP1_ENDT_REAS
					
					LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY AS p WITH (NOLOCK) ON pe.IUWP1_CLI_CD = p.PARTYID

		Update policy Status for Renewed policies that have new endorsements--
		UPDATE  p
		SET		p.PolicyStatusCode = (CASE WHEN IUWP1_POL_ST != 'CN' THEN 'RD' ELSE 'CL' END	)
		FROM	EDW_Staging.VAULT.Policy p
				INNER JOIN AW_SRC.FGEN_SG.IUMPL1H src ON src.IUWP1_POL_NO = p.PolicyCode
		WHERE
				ISNULL(PolicyRenewalOf,'')!=''
				AND IUWP1_LAST_POL_ENDT_NO > '000' ;
		--select * from DM_DataStandard.VAULT.MAP_VAULT_LOB
				--update DM_DataStandard.VAULT.MAP_VAULT_LOB
				--set ProductName='Vault Lux Collection'
				--where ProductName='Vault Lux Collections'
		*/

		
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


 
