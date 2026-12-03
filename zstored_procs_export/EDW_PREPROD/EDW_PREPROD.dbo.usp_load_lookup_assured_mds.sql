-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_lookup_assured_mds


--exec EDW_PREPROD.dbo.usp_load_lookup_assured_mds

CREATE PROCEDURE dbo.usp_load_lookup_assured_mds
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_lookup_assured_mds
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.usp_load_lookup_assured_mds.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		24/03/2024	Colin Daley       Initial version.
	******************************************************************************/
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

		DECLARE @start_date DATE = (SELECT DATEADD(DAY,-5,MAX(StartTime)) FROM etl.audit.PackageExecutionLog WHERE PackageName = 'PKG_MDS_Assured' AND STATUS = 1 AND FailureTask IS NULL)
				,@acc_period DATE = (SELECT current_partition_date FROM dbo.partition_manager WHERE table_name = 'ALL')

		IF OBJECT_ID('tempdb..#binder') IS NOT NULL DROP TABLE #binder;
		
		SELECT BINDER.policynumber AS policynumber,
           MIN(BINDER.policytype) AS policytype
		INTO #binder
		FROM
		(
			SELECT COALESCE(PLCY_NBR, 'Uncoded') AS calculatedmasterpolicy,
				   PolicyNumber AS policynumber,
				   policytype AS policytype,
				   masterpolicy AS masterpolicy
			FROM
			(
				SELECT LOOKUP_BINDER.PolicyNumber,
					   LOOKUP_BINDER.policytype,
					   LOOKUP_BINDER.masterpolicy,
					   MIN(PLCY_SECT_DET) OVER (PARTITION BY PLCY_NBR) AS min_PLCY_SECT_DET,
					   PLCY_NBR,
					   BE_ID
				FROM
				(
					SELECT MAX(   CASE
									  WHEN MasterPolicy = '' THEN
										  PolicyNumber
									  ELSE
										  MasterPolicy
								  END
							  ) AS calculatedmasterpolicy,
						   PolicyNumber,
						   MAX(   CASE
									  WHEN RTRIM(PolicyType) = 'DECLARATION - DEC SIGNING' THEN
										  'Declaration - Dec Signing'
									  WHEN RTRIM(PolicyType) = 'DECLARATION - MASTER EARNING' THEN
										  'Declaration - Master Earning'
									  WHEN RTRIM(PolicyType) = 'DECLARATION - MASTER SIGNING' THEN
										  'Declaration - Master Signing'
									  WHEN RTRIM(PolicyType) = 'MASTER' THEN
										  'Master'
									  WHEN RTRIM(PolicyType) = 'MASTER - FULL BINDER' THEN
										  'Master - Full Binder'
									  WHEN RTRIM(PolicyType) = 'MASTER - LINESLIP' THEN
										  'Master - Lineslip'
									  WHEN RTRIM(PolicyType) = 'MASTER - PRIOR SUBMIT' THEN
										  'Master - Prior Submit'
									  WHEN RTRIM(PolicyType) = 'MASTER - RATED BINDER' THEN
										  'Master - Rated Binder'
									  ELSE
										  RTRIM(PolicyType)
								  END
							  ) AS policytype,
						   MAX(MasterPolicy) AS masterpolicy,
						   MAX(YOA) AS yoa,
						   MAX(RTRIM(BordereauFrequency)) AS bordereaufrequency,
						   MAX(MasterEPI) AS masterepi,
						   'GENIUS' AS Source,
						   MAX(EPI_CCY) AS EPI_CCY
					FROM EDW_PREPROD.dbo.LOOKUP_BINDER_GENIUS BinderGenius
					GROUP BY PolicyNumber
					UNION ALL
					SELECT CASE
							   WHEN MasterPolicy = '' THEN
								   PolicyNumber
							   ELSE
								   MasterPolicy
						   END AS CalculatedMasterPolicy,
						   PolicyNumber,
						   CASE
							   WHEN PolicyType = 'MASTER' THEN
								   'Master'
							   WHEN PolicyType = 'DECLARATION - MASTER EARNING' THEN
								   'Declaration - Master Earning'
							   WHEN PolicyType = 'DECLARATION - DEC SIGNING' THEN
								   'Declaration - Dec Signing'
							   WHEN PolicyType = 'DECLARATION - MASTER SIGNING' THEN
								   'Declaration - Master Signing'
							   WHEN PolicyType = 'MASTER - CONSORTIUM' THEN
								   'Master - Consortium'
							   WHEN PolicyType = 'MASTER - FULL BINDER' THEN
								   'Master - Full Binder'
							   WHEN PolicyType = 'MASTER - GROUP POLICY' THEN
								   'Master - Group Policy'
							   WHEN PolicyType = 'MASTER - LINESLIP' THEN
								   'Master - Lineslip'
							   WHEN PolicyType = 'MASTER - PRIOR SUBMIT' THEN
								   'Master - Prior Submit'
							   WHEN PolicyType = 'MASTER - RATED BINDER' THEN
								   'Master - Rated Binder'
							   ELSE
								   PolicyType
						   END AS PolicyType,
						   MasterPolicy,
						   YOA,
						   CASE
							   WHEN BordereauFrequency = 'MONTHLY' THEN
								   'Monthly'
							   WHEN BordereauFrequency = 'QUARTERLY' THEN
								   'Quarterly'
							   WHEN BordereauFrequency = 'ANNUALLY' THEN
								   'Annual'
							   ELSE
								   BordereauFrequency
						   END AS BordereauFrequency,
						   MasterEPI,
						   'OPENBOX' AS Source,
						   EPI_CCY
					FROM EDW_PREPROD.dbo.LOOKUP_BINDER_OB MainOB
					UNION ALL
					SELECT CASE
							   WHEN LTRIM(MasterPolicy) = 'N/A' THEN
								   PolicyNumber
							   ELSE
								   MasterPolicy
						   END AS CalculatedMasterPolicy,
						   PolicyNumber,
						   CASE
							   WHEN PolicyType = 'MASTER' THEN
								   'Master'
							   WHEN PolicyType = 'DECLARATION - MASTER EARNING' THEN
								   'Declaration - Master Earning'
							   WHEN PolicyType = 'DECLARATION - DEC SIGNING' THEN
								   'Declaration - Dec Signing'
							   WHEN PolicyType = 'DECLARATION - MASTER SIGNING' THEN
								   'Declaration - Master Signing'
							   WHEN PolicyType = 'MASTER - CONSORTIUM' THEN
								   'Master - Consortium'
							   WHEN PolicyType = 'MASTER - FULL BINDER' THEN
								   'Master - Full Binder'
							   WHEN PolicyType = 'MASTER - GROUP POLICY' THEN
								   'Master - Group Policy'
							   WHEN PolicyType = 'MASTER - LINESLIP' THEN
								   'Master - Lineslip'
							   WHEN PolicyType = 'MASTER - PRIOR SUBMIT' THEN
								   'Master - Prior Submit'
							   WHEN PolicyType = 'MASTER - RATED BINDER' THEN
								   'Master - Rated Binder'
							   ELSE
								   PolicyType
						   END AS PolicyType,
						   CASE
							   WHEN LTRIM(MasterPolicy) = 'N/A' THEN
								   ''
							   ELSE
								   MasterPolicy
						   END AS MasterPolicy,
						   YOA,
						   CASE
							   WHEN BordereauFrequency = 'MONTHLY' THEN
								   'Monthly'
							   WHEN BordereauFrequency = 'QUARTERLY' THEN
								   'Quarterly'
							   WHEN BordereauFrequency = 'ANNUALLY' THEN
								   'Annual'
							   ELSE
								   BordereauFrequency
						   END AS BordereauFrequency,
						   MasterEPI,
						   'WEBSURE' AS Source,
						   EPI_CCY
					FROM EDW_PREPROD.dbo.LOOKUP_BINDER_WEBSURE WebsureBinder
				) LOOKUP_BINDER(calculatedmasterpolicy, PolicyNumber, policytype, masterpolicy, yoa, bordereaufrequency, masterepi, Source, EPI_CCY)
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
						ON calculatedmasterpolicy = mpd.PLCY_NBR
						   AND mpd.BE_ID = mpd.PLCY_SECT_DET
			) BINDER_MPD_Source_CTE
			WHERE COALESCE(min_PLCY_SECT_DET, '-9999') = COALESCE(BE_ID, '-9999')
		) BINDER
		GROUP BY BINDER.policynumber;

		CREATE INDEX indx_plcy ON #binder (policynumber);


		-- Create shortlist of assureds for main query
		IF OBJECT_ID('tempdb..#assureds_to_update') IS NOT NULL DROP TABLE #assureds_to_update;

		SELECT DISTINCT e.BE_ID AS assured_oid 
 		INTO #assureds_to_update
 		FROM EDW_PREPROD.dbo.ATT_ASSRD_EDW e
 		JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd	ON e.BE_ID = mpd.ASSRD
 		LEFT JOIN [EDW_PREPROD].WHSUSR.RS_DIRECT_UNDERWRITING FDU ON mpd.BE_ID = FDU.DIRECT_MSTR_PLCY_OID
 		WHERE mpd.policy_source IN ( 'DRAGON', 'PREMIUM', 'WEBSURE', 'OPENBOX', 'GENIUS' )
		AND (mpd.LAST_UPDT_DT >= @start_date -- any assureds with policies changed in last few days
			OR mpd.INCEPT__1 >= @start_date -- any assureds with policies incepted in last few days
			OR e.START_DATE >= @start_date -- any assureds with details changed in last few days
			OR (fdu.accounting_period_date = @acc_period AND ISNULL(FDU.PREMIUMUSD,0)<> 0)
			)  -- any assureds with premium in accounting period

		CREATE INDEX indx_plcy_oid ON #assureds_to_update (assured_oid);


		-- INSERT DATA INTO LOOKUP TABLE FOR USE BY SSIS PACKAGE WHICH LOADS INTO MDS
		TRUNCATE TABLE dbo.LOOKUP_ASSURED_MDS;

		INSERT INTO dbo.LOOKUP_ASSURED_MDS
		( [Assured Code]
		  ,[Assured Legal Name]
		  ,[Assured Name]
		  ,[Assured D&B]
		  ,[Assured Address Line 1]
		  ,[Assured Address Line 2]
		  ,[Assured Address Line 3]
		  ,[Assured Address Line 4]
		  ,[Assured Address Line 5]
		  ,[Assured Postal Code]
		  ,[Assured State]
		  ,[Assured Country]
		  ,[Assured Region]
		  ,[Assured Phone Number]
		  ,[Assured NAIC Industry Code]
		  ,[Total Premium USD])
				SELECT DISTINCT CAST(REPLACE(e.ASSRD_CD, CHAR(9),'') AS VARCHAR(250)) AS [Assured Code],
					   e.ASSRD_LEGAL_NM AS [Assured Legal Name],
					   e.BE_NAME AS [Assured Name],
					   ISNULL(REPLACE(e.ASSRD_D_AND_B, 'uncoded', ''),'') AS [Assured D&B],
					   ISNULL(REPLACE(e.ASSRD_ADDR_1, 'uncoded', ''),'') AS [Assured Address Line 1],
					   ISNULL(REPLACE(e.ASSRD_ADDR_2, 'uncoded', ''),'') AS [Assured Address Line 2],
					   ISNULL(REPLACE(e.ASSRD_ADDR_3, 'uncoded', ''),'') AS [Assured Address Line 3],
					   ISNULL(REPLACE(e.ASSRD_ADDR_4, 'uncoded', ''),'') AS [Assured Address Line 4],
					   ISNULL(REPLACE(e.ASSRD_ADDR_5, 'uncoded', ''),'') AS [Assured Address Line 5],
					   ISNULL(REPLACE(e.ASSRD_POSTAL_CD, 'uncoded', ''),'') AS [Assured Postal Code],
					   ISNULL(REPLACE(e.ASSRD_ST, 'uncoded', ''),'') AS [Assured State],
					   ISNULL(REPLACE(e.ASSRD_CTRY, 'uncoded', ''),'') AS [Assured Country],
					   ISNULL(REPLACE(e.ASSRD_REG, 'uncoded', ''),'') AS [Assured Region],
					   ISNULL(REPLACE(e.ASSRD_PHONE_NBR, 'uncoded', ''),'') AS [Assured Phone Number],
					   ISNULL(REPLACE(e.ASSRD_NAIC, 'uncoded', ''),'') AS [Assured NAIC Industry Code],
 					   ROUND(SUM(ISNULL(FDU.PREMIUMUSD,0)),0) AS [Total Premium USD]
				FROM EDW_PREPROD.dbo.ATT_ASSRD_EDW e
					JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd
						ON e.BE_ID = mpd.ASSRD
					LEFT JOIN [EDW_PREPROD].WHSUSR.RS_DIRECT_UNDERWRITING FDU
						ON mpd.BE_ID = FDU.DIRECT_MSTR_PLCY_OID
					LEFT OUTER JOIN EDW_PREPROD.dbo.VW_BRANCH BRANCH_POLICY
						ON BRANCH_POLICY.TXN_BRCH_CD = mpd.BRANCH_CD
					LEFT OUTER JOIN EDW_PREPROD.dbo.VW_PRODUCT_DEPT_LOB LOOKUP_PRODUCT_DEPT_LOB_PLCY
						ON LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Group Code] = mpd.PLCY_PROD_GRP_CD
						   AND LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Department Code] = mpd.PLCY_PROD_DEPT_CD
						   AND LOOKUP_PRODUCT_DEPT_LOB_PLCY.[LOB Code] = mpd.PLCY_LOB_CD
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY_DIRECT
						ON ATT_PLCY_DIRECT.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRKR_EDW brkr
						ON brkr.BE_ID = mpd.BRKR
						   AND NOT brkr.BE_ID LIKE 'RI_%'
					LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE aao_brkr
						ON aao_brkr.CompanyCode = brkr.BRKR_CD
					LEFT OUTER JOIN #binder
						ON mpd.PLCY_NBR = #binder.policynumber

					INNER JOIN #assureds_to_update ON e.BE_ID = #assureds_to_update.assured_oid
				WHERE e.ASSRD_CD != '-9999'
					  AND BRANCH_POLICY.TXN_BRCH_NAME NOT IN ( 'AWAC Singapore Lloyds Delta' )
					  AND mpd.policy_source IN ( 'DRAGON', 'PREMIUM', 'WEBSURE', 'OPENBOX', 'GENIUS' )
					  AND LOOKUP_PRODUCT_DEPT_LOB_PLCY.[Product Department Name] NOT IN ( 'A&H - Health', 'Bespoke', 'iBind',
																						  'Lexington MGA',
																						  'Package - Commercial Lines',
																						  'Package - Personal Lines', 'Pet',
																						  'Program Business', 'SME',
																						  'Vault Excess Liability',
																						  'Vault Home Complete',
																						  'Vault Lux Collection'
																						)
					  AND COALESCE(aao_brkr.BrokerType, '') NOT IN ( 'AA - A Gp for A&B (agent)', 'Affinity',
																	 'Agent - Financial Adviser', 'Agent - Manulife',
																	 'Agents - Motor Dealers', 'Agents - PLD',
																	 'Agents Minority', 'AL - Aviva Life',
																	 'B1 - Reverse Broker', 'B2 - Non-Reverse Broker',
																	 'Broker - PLD', 'Corporate Partner',
																	 'CR - Crown Motors Scheme', 'Direct',
																	 'Direct - Commercial', 'Direct - Personal',
																	 'Direct Individual', 'Direct Marketing',
																	 'Direct-Interglobal', 'FI - Absorption Account',
																	 'Financial Advisors', 'Global', 'IFA', 'Inchape',
																	 'Inward Treaty', 'MA - Manulife Agents', 'Manulife',
																	 'MLI', 'MP - Manulife MPF', 'Nissay Dowa Direct',
																	 'PH - Policyholder', 'R2 - Reverse RII',
																	 'R3 - Non-Reverse RII', 'R4 - RII', 'Uncoded',
																	 'VO - PD - Ordinary clt', 'VP - PD - VIP Client', 'SME',
																	 'LBA', 'Agency', 'Local Brokers & Agents',
																	 'Agent - General'
																   )
					  AND COALESCE(#binder.policytype, 'Open Market') NOT IN ( 'Declaration - Dec Signing',
																			   'Declaration - Master Earning',
																			   'Declaration - Master Signing', 'LINESLIP',
																			   'Master', 'Master - Consortium',
																			   'Master - Full Binder', 'Master - Group Policy',
																			   'Master - Lineslip',
																			   'MASTER - MARINE OPEN COVER',
																			   'MASTER - ONSHORE CONSTRUCTION',
																			   'Master - Prior Submit',
																			   'MASTER - PROFESSIONAL LINES',
																			   'Master - Rated Binder'
																			 )
					  AND NOT (
								  mpd.policy_source = 'DRAGON'
								  AND ATT_PLCY_DIRECT.DR_SUBPROGRAM IN ( 'Admitted Lawyers', 'CIBA RPG', 'DBA Lynx',
																		 'DBA Ocelot', 'DBA Small Business',
																		 'i-bind - E&O Lite', 'i-bind - Lite',
																		 'i-bind - USAID', 'InSmart RPG', 'Leisure Travel',
																		 'LPL Assure', 'ReBound RPG', 'Remington',
																		 'Signature Golf', 'Small Trucking', 'SME',
																		 'Technical Risk', 'UmbrellaPro', 'USAID', 'Wood Frame'
																	   )
							  )

					--these were the initial filters used to load history. Logic moved to #assureds_to_update temp table
					AND ( FDU.DIRECT_MSTR_PLCY_OID IS NOT NULL -- assureds with premium
						 OR FDU.DIRECT_MSTR_PLCY_OID IS NULL AND mpd.INCEPT__1 >  DATEADD(YEAR,-5,GETDATE())) -- assureds without premium txns incepting in last 5 years

					GROUP BY REPLACE(e.ASSRD_CD, CHAR(9),''),
 						 e.[START_DATE],
 						 e.ASSRD_LEGAL_NM,
 						 e.BE_NAME,
 						 e.ASSRD_D_AND_B,
 						 e.ASSRD_ADDR_1,
 						 e.ASSRD_ADDR_2,
 						 e.ASSRD_ADDR_3,
 						 e.ASSRD_ADDR_4,
 						 e.ASSRD_ADDR_5,
 						 e.ASSRD_POSTAL_CD,
 						 e.ASSRD_ST,
 						 e.ASSRD_CTRY,
 						 e.ASSRD_REG,
 						 e.ASSRD_PHONE_NBR,
 						 e.ASSRD_NAIC

							   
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

