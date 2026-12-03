-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GNS_AGEDIN_AGEDOUT_INSERT_TEST_AT

-- usp_load_LOOKUP_GNS_AGEDIN_AGEDOUT_INSERT_TEST_AT 1
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_GNS_AGEDIN_AGEDOUT_INSERT_TEST_AT]
	@ForceRunNonMonthEnd BIT=0
AS 
	/*************************************************************************************************************************************
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		28Sep2017	Carlos G.		Convertion to SP from a query that was ran manually by Tom Quinn
			2020-06-29	Gray Eastugh	Remove sandbox table dependency , add testing parameter to force proc run at non month end
			2023-01-22	SnGaikwad		SD-269146 :Added three fields(Broker Type AAO, Reassured Name, and Broker Of Record) in the table.
			2024-03-13	Kanagavel A		SF-65 :Added logic to include Thp account (leadin/out) in agedin data from source.
			2024-06-24	Ben Renshaw		SF-97 - revised allocations to use the allocation accounting period rather than the allocation date to bring it into line with the accounting treatments
			2024-08-15	Kanagavel A		SF-65 :Added logic to include hkd reporting amount calculation
	**************************************************************************************************************************************/

    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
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
			@vs_object_name VARCHAR(50) ,
			@vdtCloseDate DATETIME , 
			@vsAccountingPeriod VARCHAR(10) ,
			@vn_WrittenQuarterlySuretyTable_max_period VARCHAR(10) ,
			@vn_OutstandingQuarterlySuretyTable_max_period VARCHAR(10) ,
			@vdtProcessFromDate AS DATETIME ,
			@vdtProcessToDate AS DATETIME

	SET @vn_error  =  0
    SET @vs_process_name  =  OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed  =  0
    SET @vdt_process_start_datetime  =  CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					
		/***********************************
		Get current data date
		************************************/
		SELECT @vdt_data_datetime  =  (SELECT sql_date FROM etl.dbo.DAY WHERE today  =  1)

		/***********************************************************
		Get CloseDate for date prior to todays date
		************************************************************/

		SELECT	TOP 1 @vdtCloseDate = Closedate, @vsAccountingPeriod = ReportingMonth
		FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END
		WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WHERE today  =  1)
		ORDER	BY CloseDate DESC
 
  		/******************************************************************************************************************
		Determine if it's the close day of the account period. If it's not will do nothing
		*******************************************************************************************************************/

		IF @vdtCloseDate <> @vdt_data_datetime - 1 AND @ForceRunNonMonthEnd=0
		BEGIN
			SET @vs_user_message = 'It''s not the close date for ' + @vsAccountingPeriod + ' so final AGEDIN and AGEDOUT will not be updated'
			GOTO ENDPROC----do not run the proc
		END

	---- =================================== Table build starts
    
	DECLARE @monthEndDate DATETIME ,
			@monthEndDateForAge DATETIME ,
			@accountingPeriod VARCHAR(20) ,
			@geniusMonthEnd VARCHAR(20);

	SET		@monthEndDate = @vdtCloseDate;
	SET		@accountingPeriod = '1' + SUBSTRING(CONVERT(VARCHAR, @vdtCloseDate, 12), 1, 4) 
	SET		@geniusMonthEnd = '1' + CONVERT(VARCHAR, @vdtCloseDate, 12);

	SET		@monthEndDateForAge = DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,@monthEndDate)+1,0))



	---- =================================== AGED IN Lookup Tables  starts

	DELETE 
	FROM	EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT
	WHERE	MonthEndDate = @monthEndDate

  

	INSERT INTO EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT
	(
	    [Transaction Insurer Code],
	    [Branch Code],
	    [Branch Name],
	    [Major Account Type Code],
	    [Major Account Type Name],
	    [Minor Account Type Code],
	    Period,
	    [Journal Type],
	    [Accounting Period Month],
	    [Account Code],
	    AccountName,
	    [Account Master Name],
	    [Assured Code],
	    [Assured Name],
	    [Assured Legal Name],
	    [Payee Code],
	    [Payee Name],
	    [Product Department Code],
	    [Product Department Name],
	    [LOB Code],
	    LOB,
	    [Inception Date],
	    [Expiry Date],
	    [Claim Master Reference],
	    [Claim Name],
	    [Allocation Status Current],
	    [Allocation Status Calculated],
	    [Original Currency Code],
	    [Our Ref],
	    CededPolicyType,
	    CededPolicyTypeName,
	    [Transaction Audit Number],
	    [Other Ref],
	    [Policy Number],
	    [Transaction Type Code],
	    [Transaction Group],
	    [Settlement Due Date],
	    [Entry Date],
	    [Transaction Date],
	    [Participant Code],
	    [Participant Name],
	    [Total Unallocated Amount (Original) All],
	    [Total Unallocated Amount (USD) All],
	    [Total Unallocated CSH JNL Total],
	    [Total Unallocated Amount (USD) Insurance Items],
	    BalanceAcctg,
	    [Premium (Original)],
	    [Premium (USD)],
	    CededPremium,
	    [Brokerage (Original)],
	    [Brokerage (USD)],
	    NumberOfDaysAged,
	    [Amount Allocated Post Date (USD)],
	    [Amount Allocated Post Date (Original)],
	    [Amount Allocated Post Date (Acctg)],
	    [Aged 0-30 Days All Detail],
	    [Aged 31-60 Days All Detail],
	    [Aged 61-90 Days All Detail],
	    [Aged 91-120 Days All Detail],
	    [Aged 121-150 Days All Detail],
	    [Aged 150 Days + All Detail],
	    [Affiliate GL T1 Code],
	    [Master Affiliate Flag],
	    [Issuing Branch],
	    [Acct Transaction Branch Code],
	    [Acct Transaction Branch Name],
	    MonthEndDate
	)
	SELECT  
	CONVERT(VARCHAR(50), BLCNCD) AS [Transaction Insurer Code] ,
			CONVERT(VARCHAR(50), BLMABN) COLLATE Latin1_General_CI_AI [Branch Code] ,
			CONVERT(VARCHAR(50), usb.BranchName) COLLATE Latin1_General_CI_AI [Branch Name] ,
			CONVERT(VARCHAR(50), BLOZCD) COLLATE Latin1_General_CI_AI [Major Account Type Code] ,
			CONVERT(VARCHAR(50), BQS5TX) COLLATE Latin1_General_CI_AI [Major Account Type Name],
			CONVERT(VARCHAR(50), BLO0CD) COLLATE Latin1_General_CI_AI [Minor Account Type Code] ,
			CONVERT(VARCHAR(50), E5SQTX) COLLATE Latin1_General_CI_AI Period ,
			CASE WHEN E5RXST = '1' THEN 'Cash'
				 WHEN E5RXST = '2' THEN 'Journal'
				 WHEN E5RXST = '3' THEN 'Premium'
				 WHEN E5RXST = '4' THEN 'Claim'
				 ELSE ''
			END AS [Journal Type] ,
			'20' + SUBSTRING(E5SQTX, 1, 2) + '/' + RIGHT(E5SQTX, 2) COLLATE Latin1_General_CI_AI [Accounting Period Month] ,
			CONVERT(VARCHAR(50), BLMHCD) COLLATE Latin1_General_CI_AI [Account Code] ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(AccountCompany.NANANM, '')), ',',
					'') COLLATE Latin1_General_CI_AI AccountName ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(legname.NCLHNM, '')), ',', '') COLLATE Latin1_General_CI_AI [Account Master Name] ,
			CONVERT(VARCHAR(50), E5N1CD) COLLATE Latin1_General_CI_AI [Assured Code] ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(Company.NANANM, '')), ',', '') COLLATE Latin1_General_CI_AI [Assured Name],
			REPLACE(CONVERT(VARCHAR(50), ISNULL(legname1.NCLHNM, '')), ',', '') COLLATE Latin1_General_CI_AI [Assured Legal Name] ,
			CONVERT(VARCHAR(50), E5G0PY) [Payee Code],
			REPLACE(CONVERT(VARCHAR(50), ISNULL(PayeeCo.NANANM, '')), ',', '') COLLATE Latin1_General_CI_AI [Payee Name] ,
			CONVERT(VARCHAR(50), mpd.plcy_prod_dept_cd) COLLATE Latin1_General_CI_AI [Product Department Code] ,
			CONVERT(VARCHAR(50), mpd.PLCY_PROD_DEPT_NAME) COLLATE Latin1_General_CI_AI [Product Department Name] ,
			CONVERT(VARCHAR(50), mpd.PLCY_LOB_CD) COLLATE Latin1_General_CI_AI [LOB Code] ,
			CONVERT(VARCHAR(50), mpd.PLCY_LOB_NAME) COLLATE Latin1_General_CI_AI [LOB] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MAICDT)) [Inception Date] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MAEKDT)) [Expiry Date] ,
			CONVERT(VARCHAR(50), ISNULL(FAFAMR, '')) COLLATE Latin1_General_CI_AI [Claim Master Reference] ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(FAFATL, '')), ',', '') COLLATE Latin1_General_CI_AI [Claim Name] ,
			CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
				 WHEN E5TARI = '2' THEN 'Fully Allocated'
				 WHEN E5TARI = '3' THEN 'Partially Allocated'
				 WHEN E5TARI = '4' THEN 'Provisionally Allocated'
				 WHEN E5TARI = '5' THEN 'Pre-allocated'
			END [Allocation Status Current] ,
			--==========================
			CASE WHEN E5TARI = '2'
				 THEN CASE WHEN E5TARB - E5TARG - E5E5AB - E5E5A9
								+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
										 THEN allocs.allocamtUSD
											  + allocs.settxdiffusd
										 ELSE 0
									END ) <> 0 THEN 'Fully Unallocated'
						   ELSE CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
									 WHEN E5TARI = '2' THEN 'Fully Allocated'
									 WHEN E5TARI = '3' THEN 'Partially Allocated'
									 WHEN E5TARI = '4'
									 THEN 'Provisionally Allocated'
									 WHEN E5TARI = '5' THEN 'Pre-allocated'
								END
					  END
				 ELSE CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
						   WHEN E5TARI = '2' THEN 'Fully Allocated'
						   WHEN E5TARI = '3' THEN 'Partially Allocated'
						   WHEN E5TARI = '4' THEN 'Provisionally Allocated'
						   WHEN E5TARI = '5' THEN 'Pre-allocated'
					  END
			END [Allocation Status Calculated] ,


			--==
			CONVERT(VARCHAR(50), ORIG_CURR_CD) COLLATE Latin1_General_CI_AI [Original Currency Code] ,
			REPLACE(CONVERT(VARCHAR(50), E5TAQR), ',', '') COLLATE Latin1_General_CI_AI [Our Ref] ,
			CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_CD, '')) COLLATE Latin1_General_CI_AI CededPolicyType ,
			CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_NAME, '')) COLLATE Latin1_General_CI_AI CededPolicyTypeName ,
			CONVERT(VARCHAR(50), E5TAQV) COLLATE Latin1_General_CI_AI [Transaction Audit Number] ,
			REPLACE(CONVERT(VARCHAR(50), E5TAQS), ',', '') COLLATE Latin1_General_CI_AI [Other Ref] ,
			CONVERT(VARCHAR(50), LTRIM(RTRIM(MAPORF))) COLLATE Latin1_General_CI_AI [Policy Number] ,
			CONVERT(VARCHAR(50), E5TRRF) COLLATE Latin1_General_CI_AI [Transaction Type Code] ,
			CASE WHEN E5TRRF IN ( 'CSH', 'JNL' ) THEN '02 Cash/Journal'
				 ELSE '01 Insurance'
			END AS [Transaction Group] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E5SIDT)) [Settlement Due Date] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E5DJD1)) [Entry Date] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E5FGTD)) [Transaction Date] ,
			CONVERT(VARCHAR(50), E5S1NC) COLLATE Latin1_General_CI_AI [Participant Code] ,
			REPLACE(ISNULL(partname.NANANM, ''), ',', '') AS [Participant Name] ,
			E5TARC - E5TARH - E5E5A7
			+ ( CASE WHEN allocs.allocamtORIG IS NOT NULL THEN allocs.allocamtORIG
					 ELSE 0
				END ) [Total Unallocated Amount (Original) All] ,
			--====================================
			E5TARB - E5TARG - E5E5AB - E5E5A9
			+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
					 THEN allocs.allocamtUSD + allocs.settxdiffusd
					 ELSE 0
				END ) [Total Unallocated Amount (USD) All]  ,
			CASE WHEN E5TRRF IN ( 'CSH', 'JNL' )
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Total Unallocated CSH JNL Total] ,
			CASE WHEN E5TRRF NOT IN ( 'CSH', 'JNL' )
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Total Unallocated Amount (USD) Insurance Items] ,
			--====================================
			E5TARA - E5TARE - E5E5AA - E5E5A8
			+ ( CASE WHEN allocs.allocamtAcctg IS NOT NULL
					 THEN allocs.allocamtAcctg + allocs.settxdiffacctg
					 ELSE 0
				END ) BalanceAcctg ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' )
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
						ELSE prm.premium
				   END, 0) AS [Premium (Original)] ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' )
						THEN E5TARA - E5TARE - E5E5AA - E5E5A8
							 + ( CASE WHEN allocs.allocamtAcctg IS NOT NULL
									  THEN allocs.allocamtAcctg
										   + allocs.settxdiffacctg
									  ELSE 0
								 END )
						ELSE prm.premiumUSD
				   END, 0) AS [Premium (USD)] ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' ) THEN 0
						ELSE prm.premium
				   END, 0) AS CededPremium ,
			ISNULL(comms.commission, 0) AS [Brokerage (Original)] ,
			ISNULL(comms.commissionUSD, 0) AS [Brokerage (USD)] ,
			-- DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT), @monthEndDate) + 1 NumberOfDaysAged ,
			DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT), @monthEndDateForAge)  NumberOfDaysAged ,
			CASE WHEN allocs.allocamtUSD IS NOT NULL
				 THEN allocs.allocamtUSD + allocs.settxdiffusd
				 ELSE 0
			END AS [Amount Allocated Post Date (USD)] ,
			CASE WHEN allocs.allocamtORIG IS NOT NULL THEN allocs.allocamtORIG
				 ELSE 0
			END AS [Amount Allocated Post Date (Original)]  ,
			CASE WHEN allocs.allocamtAcctg IS NOT NULL
				 THEN allocs.allocamtAcctg + allocs.settxdiffacctg
				 ELSE 0
			END AS [Amount Allocated Post Date (Acctg)]  ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT = '01/01/1900'
					  OR DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								  @monthEndDateForAge)  <= 30
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 0-30 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 31
													  AND     60
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 31-60 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 61
													  AND     90
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 61-90 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 91
													  AND     120
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 91-120 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 121
													  AND     150
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 121-150 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  > 150
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 150 Days + All Detail],
			aff.AFFILIATE_GL_T1CODE [Affiliate GL T1 Code] ,
			ISNULL(aww.TypeAWW, 'X') [Master Affiliate Flag] ,
			CASE WHEN aww.TypeAWW IN ( 'A', 'S' )
								 THEN aff.AFFILIATE_BRANCH_NAME
								 ELSE CONVERT(VARCHAR(50), usbtxn.BranchName ) COLLATE Latin1_General_CI_AI
							END AS [Issuing Branch],
			E0MABN AS [Acct Transaction Branch Code] ,
			usbtxn.BranchName AS [Acct Transaction Branch Name],
			@monthEndDate AS MonthEndDate 
--	INTO    Sandbox.dbo.LOOKUP_GNS_AGEDIN_TEST_AT
	FROM    AW_SRC.genius_extract.ZSE5DF00_StatisticsPosting --
			LEFT OUTER JOIN AW_SRC.genius_extract.ZSE0DF00_StatisticsHeader ON E0E0CD = E5E0CD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABLDF00_AccountMaster ON BLMPNB = E5MPNB
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABQDF00_MajorAccountType ON BLOZCD = BQOZCD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABRDF00_MinorAccountType ON BLO0CD = BRO0CD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name Company ON E5N1CD = Company.NANACD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name PayeeCo ON E5G0PY = PayeeCo.NANACD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name AccountCompany ON BLMHCD = AccountCompany.NANACD
			LEFT OUTER JOIN ( SELECT    tbl1.NCNACD ,
										tbl1.NCEDSQ ,
										cd.NCLHNM ,
										cd.NCADNM ,
										CASE WHEN cd.NCSTDT = '400101'
											 THEN '1010101'
											 ELSE cd.NCSTDT
										END AS ncstdt
							  FROM      SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail cd
										INNER JOIN ( SELECT NCNACD ,
															MAX(NCEDSQ) AS NCEDSQ
													 FROM   SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
													 WHERE  ( NCNQSQ = N'001' )
															AND NCNACD <> ''
													 GROUP BY NCNACD
												   ) tbl1 ON tbl1.NCNACD = cd.NCNACD
															 AND tbl1.NCEDSQ = cd.NCEDSQ
							  WHERE     ( cd.NCNQSQ = N'001' )
										AND cd.NCNACD <> ''
							) legname ON legname.NCNACD = BLMHCD
			LEFT OUTER JOIN ( SELECT    tbl1.NCNACD ,
										tbl1.NCEDSQ ,
										cd.NCLHNM ,
										cd.NCADNM ,
										CASE WHEN cd.NCSTDT = '400101'
											 THEN '1010101'
											 ELSE cd.NCSTDT
										END AS ncstdt
							  FROM      SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail cd
										INNER JOIN ( SELECT NCNACD ,
															MAX(NCEDSQ) AS NCEDSQ
													 FROM   SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
													 WHERE  ( NCNQSQ = N'001' )
															AND NCNACD <> ''
													 GROUP BY NCNACD
												   ) tbl1 ON tbl1.NCNACD = cd.NCNACD
															 AND tbl1.NCEDSQ = cd.NCEDSQ
							  WHERE     ( cd.NCNQSQ = N'001' )
										AND cd.NCNACD <> ''
							) legname1 ON legname1.NCNACD = E5N1CD
        
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name partname ON E5S1NC = partname.NANACD
			---============================== ALLOCS
			LEFT OUTER JOIN ( SELECT    M4MINB ,
										--M4MQNB ,
										--M4CNCD company ,
										SUM(M4B314) allocamtUSD ,
										SUM(M4B312) allocamtORIG ,
										SUM(M4B313) allocamtAcctg ,
										SUM(M4E5AB) settxdiffusd ,
										SUM(M4E5AA) settxdiffacctg
							  FROM      AW_SRC.genius_extract.ZSM4DF00_StatisticsPostingAmount zsm4
							  LEFT JOIN AW_SRC.genius_extract.ZSBUDF00_AllocationSession zsbu
									ON zsbu.BUOOCD = zsm4.M4OOCD
									AND zsbu.BUSQTX >= LEFT(zsm4.M4B320, 5)
							  WHERE     COALESCE(zsbu.BUSQTX + '01', zsm4.M4B320) > @geniusMonthEnd
							  GROUP BY  M4MINB --, M4MQNB --,M4CNCD 
							) allocs ON --allocs.company = e5cncd AND 
							allocs.M4MINB = E5MINB
			---============================== ALLOCS
			LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = E5M1CD COLLATE DATABASE_DEFAULT
																  AND moc.END_DATE = '12/31/9999'
			LEFT OUTER JOIN AW_SRC.genius_extract.ZUMADF00_Master ON E5MANU = MAMANU
																  AND E5MASE = MAMASE
			LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS premium ,
										SUM(E3E3A2) AS premiumUSD ,
										E3E0CD ,
										E3E6CD
							  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
							  WHERE     E3AMCD = 'prm'
							  GROUP BY  E3E0CD ,
										E3E6CD
							) prm ON E5E0CD = prm.E3E0CD
									 AND E5E6CD = prm.E3E6CD
			LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS commission ,
										SUM(E3E3A2) AS commissionUSD ,
										E3E0CD ,
										E3E6CD
							  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
										INNER JOIN AW_SRC.genius_extract.ICRUREP_INCASRevenueCode ON IAAMCD = E3AMCD
							  WHERE     IAEXFG = 'Y'
							  AND		IAAMCD IN ('BRK','COM')
							  GROUP BY  E3E0CD ,
										E3E6CD
							) comms ON E5E0CD = comms.E3E0CD
									   AND E5E6CD = comms.E3E6CD
			LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings usb ON usb.Branch = BLMABN
			LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings usbtxn ON usbtxn.Branch = e0MABN
			LEFT OUTER JOIN ( SELECT DISTINCT
										MAPORF PLCY_NBR ,
										E2C1CD plcy_prod_dept_cd ,
										c1.C1C1DS PLCY_PROD_DEPT_NAME ,
										MAX(E2C2CD) PLCY_LOB_CD ,
										MAX(c2.C2C2DS) PLCY_LOB_NAME ,
										E2E0CD
							  FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master
										INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection zse2 ON E2MANU = MAMANU
																  AND E2MASE = MAMASE
										INNER JOIN SRC_GENIUS_DB.dbo.ZHC1DF00_Class1 c1 ON c1.C1C1CD = E2C1CD
										INNER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 c2 ON c2.C2C2CD = E2C2CD
										GROUP BY MAPORF ,
										E2C1CD ,
										c1.C1C1DS ,zse2.E2E0CD
							) mpd ON MAPORF = mpd.PLCY_NBR
									 AND E5E0CD = mpd.E2E0CD
			LEFT OUTER JOIN ( SELECT DISTINCT
										G0E0CD ,
										FAFAMR ,
										FAFATL
							  FROM      AW_SRC.genius_extract.ZKG0DF00_ClaimTransHeader
										LEFT OUTER JOIN AW_SRC.genius_extract.ZKFADF00_ClaimMaster ON G0FANO = FAFANO
							) clm ON clm.G0E0CD = E0E0CD
			LEFT OUTER JOIN ( SELECT DISTINCT
										PLCY_NBR ,
										PLCY_TYPE_NAME ,
										PLCY_TYPE_CD
							  FROM      EDW_PREPROD.dbo.MAP_POLICY_RI
							) mpr ON mpr.PLCY_NBR = LTRIM(RTRIM(E5TAQR)) COLLATE DATABASE_DEFAULT
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW aff ON MAPORF COLLATE Latin1_General_CI_AI = aff.PLCY_NBR
			LEFT OUTER JOIN EDW_Staging.dbo.STG_CBE_AWW aww ON MAPORF COLLATE Latin1_General_CI_AI = aww.PolicyNumber
	WHERE   1 = 1
			AND BLOZCD <> 'P&L'
			AND BLO0CD <> 'BNK'
			AND BLMHCD <> 'WOFF'
			AND BLO0CD = 'BRK'
			AND E5SQTX <= @accountingPeriod
			--and ((E5TRRF IN ( 'CSH', 'JNL' ) AND e5RZST = '1') OR e5trrf NOT IN ( 'CSH', 'JNL' )) -- completed
			AND E5RZST = '1'
			AND ( E5TARB - E5TARG - E5E5AB - E5E5A9
				  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
						   THEN allocs.allocamtUSD + allocs.settxdiffusd
						   ELSE 0
					  END ) ) <> 0;


-- End Aged In Lookup insert

-- Add logic to include THP accounts for Europe and Hongkong

	INSERT INTO EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT
	(
	    [Transaction Insurer Code],
	    [Branch Code],
	    [Branch Name],
	    [Major Account Type Code],
	    [Major Account Type Name],
	    [Minor Account Type Code],
	    Period,
	    [Journal Type],
	    [Accounting Period Month],
	    [Account Code],
	    AccountName,
	    [Account Master Name],
	    [Assured Code],
	    [Assured Name],
	    [Assured Legal Name],
	    [Payee Code],
	    [Payee Name],
	    [Product Department Code],
	    [Product Department Name],
	    [LOB Code],
	    LOB,
	    [Inception Date],
	    [Expiry Date],
	    [Claim Master Reference],
	    [Claim Name],
	    [Allocation Status Current],
	    [Allocation Status Calculated],
	    [Original Currency Code],
	    [Our Ref],
	    CededPolicyType,
	    CededPolicyTypeName,
	    [Transaction Audit Number],
	    [Other Ref],
	    [Policy Number],
	    [Transaction Type Code],
	    [Transaction Group],
	    [Settlement Due Date],
	    [Entry Date],
	    [Transaction Date],
	    [Participant Code],
	    [Participant Name],
	    [Total Unallocated Amount (Original) All],
	    [Total Unallocated Amount (USD) All],
	    [Total Unallocated CSH JNL Total],
	    [Total Unallocated Amount (USD) Insurance Items],
	    BalanceAcctg,
	    [Premium (Original)],
	    [Premium (USD)],
	    CededPremium,
	    [Brokerage (Original)],
	    [Brokerage (USD)],
	    NumberOfDaysAged,
	    [Amount Allocated Post Date (USD)],
	    [Amount Allocated Post Date (Original)],
	    [Amount Allocated Post Date (Acctg)],
	    [Aged 0-30 Days All Detail],
	    [Aged 31-60 Days All Detail],
	    [Aged 61-90 Days All Detail],
	    [Aged 91-120 Days All Detail],
	    [Aged 121-150 Days All Detail],
	    [Aged 150 Days + All Detail],
	    [Affiliate GL T1 Code],
	    [Master Affiliate Flag],
	    [Issuing Branch],
	    [Acct Transaction Branch Code],
	    [Acct Transaction Branch Name],
	    MonthEndDate
	)
	SELECT  
	CONVERT(VARCHAR(50), BLCNCD) AS [Transaction Insurer Code] ,
			CONVERT(VARCHAR(50), BLMABN) COLLATE Latin1_General_CI_AI [Branch Code] ,
			CONVERT(VARCHAR(50), usb.BranchName) COLLATE Latin1_General_CI_AI [Branch Name] ,
			CONVERT(VARCHAR(50), BLOZCD) COLLATE Latin1_General_CI_AI [Major Account Type Code] ,
			CONVERT(VARCHAR(50), BQS5TX) COLLATE Latin1_General_CI_AI [Major Account Type Name],
			CONVERT(VARCHAR(50), BLO0CD) COLLATE Latin1_General_CI_AI [Minor Account Type Code] ,
			CONVERT(VARCHAR(50), E5SQTX) COLLATE Latin1_General_CI_AI Period ,
			CASE WHEN E5RXST = '1' THEN 'Cash'
				 WHEN E5RXST = '2' THEN 'Journal'
				 WHEN E5RXST = '3' THEN 'Premium'
				 WHEN E5RXST = '4' THEN 'Claim'
				 ELSE ''
			END AS [Journal Type] ,
			'20' + SUBSTRING(E5SQTX, 1, 2) + '/' + RIGHT(E5SQTX, 2) COLLATE Latin1_General_CI_AI [Accounting Period Month] ,
			CONVERT(VARCHAR(50), BLMHCD) COLLATE Latin1_General_CI_AI [Account Code] ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(AccountCompany.NANANM, '')), ',',
					'') COLLATE Latin1_General_CI_AI AccountName ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(legname.NCLHNM, '')), ',', '') COLLATE Latin1_General_CI_AI [Account Master Name] ,
			CONVERT(VARCHAR(50), E5N1CD) COLLATE Latin1_General_CI_AI [Assured Code] ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(Company.NANANM, '')), ',', '') COLLATE Latin1_General_CI_AI [Assured Name],
			REPLACE(CONVERT(VARCHAR(50), ISNULL(legname1.NCLHNM, '')), ',', '') COLLATE Latin1_General_CI_AI [Assured Legal Name] ,
			CONVERT(VARCHAR(50), E5G0PY) [Payee Code],
			REPLACE(CONVERT(VARCHAR(50), ISNULL(PayeeCo.NANANM, '')), ',', '') COLLATE Latin1_General_CI_AI [Payee Name] ,
			CONVERT(VARCHAR(50), mpd.plcy_prod_dept_cd) COLLATE Latin1_General_CI_AI [Product Department Code] ,
			CONVERT(VARCHAR(50), mpd.PLCY_PROD_DEPT_NAME) COLLATE Latin1_General_CI_AI [Product Department Name] ,
			CONVERT(VARCHAR(50), mpd.PLCY_LOB_CD) COLLATE Latin1_General_CI_AI [LOB Code] ,
			CONVERT(VARCHAR(50), mpd.PLCY_LOB_NAME) COLLATE Latin1_General_CI_AI [LOB] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MAICDT)) [Inception Date] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(MAEKDT)) [Expiry Date] ,
			CONVERT(VARCHAR(50), ISNULL(FAFAMR, '')) COLLATE Latin1_General_CI_AI [Claim Master Reference] ,
			REPLACE(CONVERT(VARCHAR(50), ISNULL(FAFATL, '')), ',', '') COLLATE Latin1_General_CI_AI [Claim Name] ,
			CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
				 WHEN E5TARI = '2' THEN 'Fully Allocated'
				 WHEN E5TARI = '3' THEN 'Partially Allocated'
				 WHEN E5TARI = '4' THEN 'Provisionally Allocated'
				 WHEN E5TARI = '5' THEN 'Pre-allocated'
			END [Allocation Status Current] ,
			--==========================
			CASE WHEN E5TARI = '2'
				 THEN CASE WHEN E5TARB - E5TARG - E5E5AB - E5E5A9
								+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
										 THEN allocs.allocamtUSD
											  + allocs.settxdiffusd
										 ELSE 0
									END ) <> 0 THEN 'Fully Unallocated'
						   ELSE CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
									 WHEN E5TARI = '2' THEN 'Fully Allocated'
									 WHEN E5TARI = '3' THEN 'Partially Allocated'
									 WHEN E5TARI = '4'
									 THEN 'Provisionally Allocated'
									 WHEN E5TARI = '5' THEN 'Pre-allocated'
								END
					  END
				 ELSE CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
						   WHEN E5TARI = '2' THEN 'Fully Allocated'
						   WHEN E5TARI = '3' THEN 'Partially Allocated'
						   WHEN E5TARI = '4' THEN 'Provisionally Allocated'
						   WHEN E5TARI = '5' THEN 'Pre-allocated'
					  END
			END [Allocation Status Calculated] ,


			--==
			CONVERT(VARCHAR(50), ORIG_CURR_CD) COLLATE Latin1_General_CI_AI [Original Currency Code] ,
			REPLACE(CONVERT(VARCHAR(50), E5TAQR), ',', '') COLLATE Latin1_General_CI_AI [Our Ref] ,
			CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_CD, '')) COLLATE Latin1_General_CI_AI CededPolicyType ,
			CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_NAME, '')) COLLATE Latin1_General_CI_AI CededPolicyTypeName ,
			CONVERT(VARCHAR(50), E5TAQV) COLLATE Latin1_General_CI_AI [Transaction Audit Number] ,
			REPLACE(CONVERT(VARCHAR(50), E5TAQS), ',', '') COLLATE Latin1_General_CI_AI [Other Ref] ,
			CONVERT(VARCHAR(50), LTRIM(RTRIM(MAPORF))) COLLATE Latin1_General_CI_AI [Policy Number] ,
			CONVERT(VARCHAR(50), E5TRRF) COLLATE Latin1_General_CI_AI [Transaction Type Code] ,
			CASE WHEN E5TRRF IN ( 'CSH', 'JNL' ) THEN '02 Cash/Journal'
				 ELSE '01 Insurance'
			END AS [Transaction Group] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E5SIDT)) [Settlement Due Date] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E5DJD1)) [Entry Date] ,
			CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(E5FGTD)) [Transaction Date] ,
			CONVERT(VARCHAR(50), E5S1NC) COLLATE Latin1_General_CI_AI [Participant Code] ,
			REPLACE(ISNULL(partname.NANANM, ''), ',', '') AS [Participant Name] ,
			E5TARC - E5TARH - E5E5A7
			+ ( CASE WHEN allocs.allocamtORIG IS NOT NULL THEN allocs.allocamtORIG
					 ELSE 0
				END ) [Total Unallocated Amount (Original) All] ,
			--====================================
			E5TARB - E5TARG - E5E5AB - E5E5A9
			+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
					 THEN allocs.allocamtUSD + allocs.settxdiffusd
					 ELSE 0
				END ) [Total Unallocated Amount (USD) All]  ,
			CASE WHEN E5TRRF IN ( 'CSH', 'JNL' )
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Total Unallocated CSH JNL Total] ,
			CASE WHEN E5TRRF NOT IN ( 'CSH', 'JNL' )
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Total Unallocated Amount (USD) Insurance Items] ,
			--====================================
			E5TARA - E5TARE - E5E5AA - E5E5A8
			+ ( CASE WHEN allocs.allocamtAcctg IS NOT NULL
					 THEN allocs.allocamtAcctg + allocs.settxdiffacctg
					 ELSE 0
				END ) BalanceAcctg ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' )
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
						ELSE prm.premium
				   END, 0) AS [Premium (Original)] ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' )
						THEN E5TARA - E5TARE - E5E5AA - E5E5A8
							 + ( CASE WHEN allocs.allocamtAcctg IS NOT NULL
									  THEN allocs.allocamtAcctg
										   + allocs.settxdiffacctg
									  ELSE 0
								 END )
						ELSE prm.premiumUSD
				   END, 0) AS [Premium (USD)] ,
			ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' ) THEN 0
						ELSE prm.premium
				   END, 0) AS CededPremium ,
			ISNULL(comms.commission, 0) AS [Brokerage (Original)] ,
			ISNULL(comms.commissionUSD, 0) AS [Brokerage (USD)] ,
			-- DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT), @monthEndDate) + 1 NumberOfDaysAged ,
			DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT), @monthEndDateForAge)  NumberOfDaysAged ,
			CASE WHEN allocs.allocamtUSD IS NOT NULL
				 THEN allocs.allocamtUSD + allocs.settxdiffusd
				 ELSE 0
			END AS [Amount Allocated Post Date (USD)] ,
			CASE WHEN allocs.allocamtORIG IS NOT NULL THEN allocs.allocamtORIG
				 ELSE 0
			END AS [Amount Allocated Post Date (Original)]  ,
			CASE WHEN allocs.allocamtAcctg IS NOT NULL
				 THEN allocs.allocamtAcctg + allocs.settxdiffacctg
				 ELSE 0
			END AS [Amount Allocated Post Date (Acctg)]  ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT = '01/01/1900'
					  OR DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								  @monthEndDateForAge)  <= 30
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 0-30 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 31
													  AND     60
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 31-60 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 61
													  AND     90
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 61-90 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 91
													  AND     120
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 91-120 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  BETWEEN 121
													  AND     150
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 121-150 Days All Detail] ,
			CASE WHEN EDW_Staging.dbo.udfOconv(E5SIDT) COLLATE DATABASE_DEFAULT <> '01/01/1900'
					  AND DATEDIFF(DAY, EDW_Staging.dbo.udfOconv(E5SIDT),
								   @monthEndDateForAge)  > 150
				 THEN E5TARB - E5TARG - E5E5AB - E5E5A9
					  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
							   THEN allocs.allocamtUSD + allocs.settxdiffusd
							   ELSE 0
						  END )
				 ELSE 0
			END AS [Aged 150 Days + All Detail],
			aff.AFFILIATE_GL_T1CODE [Affiliate GL T1 Code] ,
			ISNULL(aww.TypeAWW, 'X') [Master Affiliate Flag] ,
			CASE WHEN aww.TypeAWW IN ( 'A', 'S' )
								 THEN aff.AFFILIATE_BRANCH_NAME
								 ELSE CONVERT(VARCHAR(50), usbtxn.BranchName ) COLLATE Latin1_General_CI_AI
							END AS [Issuing Branch],
			E0MABN AS [Acct Transaction Branch Code] ,
			usbtxn.BranchName AS [Acct Transaction Branch Name],
			@monthEndDate AS MonthEndDate 
--	INTO    Sandbox.dbo.LOOKUP_GNS_AGEDIN_TEST_AT
	FROM    AW_SRC.genius_extract.ZSE5DF00_StatisticsPosting --
			LEFT OUTER JOIN AW_SRC.genius_extract.ZSE0DF00_StatisticsHeader ON E0E0CD = E5E0CD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABLDF00_AccountMaster ON BLMPNB = E5MPNB
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABQDF00_MajorAccountType ON BLOZCD = BQOZCD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZABRDF00_MinorAccountType ON BLO0CD = BRO0CD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name Company ON E5N1CD = Company.NANACD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name PayeeCo ON E5G0PY = PayeeCo.NANACD
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name AccountCompany ON BLMHCD = AccountCompany.NANACD
			LEFT OUTER JOIN ( SELECT    tbl1.NCNACD ,
										tbl1.NCEDSQ ,
										cd.NCLHNM ,
										cd.NCADNM ,
										CASE WHEN cd.NCSTDT = '400101'
											 THEN '1010101'
											 ELSE cd.NCSTDT
										END AS ncstdt
							  FROM      SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail cd
										INNER JOIN ( SELECT NCNACD ,
															MAX(NCEDSQ) AS NCEDSQ
													 FROM   SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
													 WHERE  ( NCNQSQ = N'001' )
															AND NCNACD <> ''
													 GROUP BY NCNACD
												   ) tbl1 ON tbl1.NCNACD = cd.NCNACD
															 AND tbl1.NCEDSQ = cd.NCEDSQ
							  WHERE     ( cd.NCNQSQ = N'001' )
										AND cd.NCNACD <> ''
							) legname ON legname.NCNACD = BLMHCD
			LEFT OUTER JOIN ( SELECT    tbl1.NCNACD ,
										tbl1.NCEDSQ ,
										cd.NCLHNM ,
										cd.NCADNM ,
										CASE WHEN cd.NCSTDT = '400101'
											 THEN '1010101'
											 ELSE cd.NCSTDT
										END AS ncstdt
							  FROM      SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail cd
										INNER JOIN ( SELECT NCNACD ,
															MAX(NCEDSQ) AS NCEDSQ
													 FROM   SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
													 WHERE  ( NCNQSQ = N'001' )
															AND NCNACD <> ''
													 GROUP BY NCNACD
												   ) tbl1 ON tbl1.NCNACD = cd.NCNACD
															 AND tbl1.NCEDSQ = cd.NCEDSQ
							  WHERE     ( cd.NCNQSQ = N'001' )
										AND cd.NCNACD <> ''
							) legname1 ON legname1.NCNACD = E5N1CD
        
			LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name partname ON E5S1NC = partname.NANACD
			---============================== ALLOCS
			LEFT OUTER JOIN ( SELECT    M4MINB ,
										--M4MQNB ,
										--M4CNCD company ,
										SUM(M4B314) allocamtUSD ,
										SUM(M4B312) allocamtORIG ,
										SUM(M4B313) allocamtAcctg ,
										SUM(M4E5AB) settxdiffusd ,
										SUM(M4E5AA) settxdiffacctg
							  FROM      AW_SRC.genius_extract.ZSM4DF00_StatisticsPostingAmount zsm4
							  LEFT JOIN AW_SRC.genius_extract.ZSBUDF00_AllocationSession zsbu
									ON zsbu.BUOOCD = zsm4.M4OOCD
									AND zsbu.BUSQTX >= LEFT(zsm4.M4B320, 5)
							  WHERE     COALESCE(zsbu.BUSQTX + '01', zsm4.M4B320) > @geniusMonthEnd
							  GROUP BY  M4MINB --, M4MQNB --,M4CNCD 
							) allocs ON --allocs.company = e5cncd AND 
							allocs.M4MINB = E5MINB
			---============================== ALLOCS
			LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = E5M1CD COLLATE DATABASE_DEFAULT
																  AND moc.END_DATE = '12/31/9999'
			LEFT OUTER JOIN AW_SRC.genius_extract.ZUMADF00_Master ON E5MANU = MAMANU
																  AND E5MASE = MAMASE
			LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS premium ,
										SUM(E3E3A2) AS premiumUSD ,
										E3E0CD ,
										E3E6CD
							  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
							  WHERE     E3AMCD = 'prm'
							  GROUP BY  E3E0CD ,
										E3E6CD
							) prm ON E5E0CD = prm.E3E0CD
									 AND E5E6CD = prm.E3E6CD
			LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS commission ,
										SUM(E3E3A2) AS commissionUSD ,
										E3E0CD ,
										E3E6CD
							  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
										INNER JOIN AW_SRC.genius_extract.ICRUREP_INCASRevenueCode ON IAAMCD = E3AMCD
							  WHERE     IAEXFG = 'Y'
							  AND		IAAMCD IN ('BRK','COM')
							  GROUP BY  E3E0CD ,
										E3E6CD
							) comms ON E5E0CD = comms.E3E0CD
									   AND E5E6CD = comms.E3E6CD
			LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings usb ON usb.Branch = BLMABN
			LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings usbtxn ON usbtxn.Branch = e0MABN
			LEFT OUTER JOIN ( SELECT DISTINCT
										MAPORF PLCY_NBR ,
										E2C1CD plcy_prod_dept_cd ,
										c1.C1C1DS PLCY_PROD_DEPT_NAME ,
										MAX(E2C2CD) PLCY_LOB_CD ,
										MAX(c2.C2C2DS) PLCY_LOB_NAME ,
										E2E0CD
							  FROM      SRC_GENIUS_DB.dbo.ZUMADF00_Master
										INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection zse2 ON E2MANU = MAMANU
																  AND E2MASE = MAMASE
										INNER JOIN SRC_GENIUS_DB.dbo.ZHC1DF00_Class1 c1 ON c1.C1C1CD = E2C1CD
										INNER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 c2 ON c2.C2C2CD = E2C2CD
										GROUP BY MAPORF ,
										E2C1CD ,
										c1.C1C1DS ,zse2.E2E0CD
							) mpd ON MAPORF = mpd.PLCY_NBR
									 AND E5E0CD = mpd.E2E0CD
			LEFT OUTER JOIN ( SELECT DISTINCT
										G0E0CD ,
										FAFAMR ,
										FAFATL
							  FROM      AW_SRC.genius_extract.ZKG0DF00_ClaimTransHeader
										LEFT OUTER JOIN AW_SRC.genius_extract.ZKFADF00_ClaimMaster ON G0FANO = FAFANO
							) clm ON clm.G0E0CD = E0E0CD
			LEFT OUTER JOIN ( SELECT DISTINCT
										PLCY_NBR ,
										PLCY_TYPE_NAME ,
										PLCY_TYPE_CD
							  FROM      EDW_PREPROD.dbo.MAP_POLICY_RI
							) mpr ON mpr.PLCY_NBR = LTRIM(RTRIM(E5TAQR)) COLLATE DATABASE_DEFAULT
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW aff ON MAPORF COLLATE Latin1_General_CI_AI = aff.PLCY_NBR
			LEFT OUTER JOIN EDW_Staging.dbo.STG_CBE_AWW aww ON MAPORF COLLATE Latin1_General_CI_AI = aww.PolicyNumber
	WHERE   1 = 1
			AND BLOZCD <> 'P&L'
			AND BLO0CD <> 'BNK'
			AND BLMHCD <> 'WOFF'
			AND BLO0CD = 'THP'
			AND E5SQTX <= @accountingPeriod
			AND CONVERT(VARCHAR(50), BLCNCD) in ('AWAS','AWAE')
			--and ((E5TRRF IN ( 'CSH', 'JNL' ) AND e5RZST = '1') OR e5trrf NOT IN ( 'CSH', 'JNL' )) -- completed
			AND E5RZST = '1'
			AND ( E5TARB - E5TARG - E5E5AB - E5E5A9
				  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
						   THEN allocs.allocamtUSD + allocs.settxdiffusd
						   ELSE 0
					  END ) ) <> 0;
-- Add logic to include THP accounts for Europe and Hongkong


/*	INSERT	INTO EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT
	SELECT  *
	FROM	Sandbox.dbo.LOOKUP_GNS_AGEDIN_TEST_AT
*/
	---- =================================== AGED OUT Lookup Tables  starts
	DELETE 
	FROM	EDW_PREPROD.dbo.LOOKUP_GNS_AGEDOUT
	WHERE	MonthEndDate = @monthEndDate

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_GNS_AGEDOUT
		(
			IssuingCompanyCode,
			BranchCode,
			BranchName,
			MajorAccType,
			MajorAccTypeText,
			MinorAcctType,
			Period,
			JournalType,
			AccountingPeriod,
			AccountCode,
			CompanyCode,
			CompanyName,
			ProductDepartmentCode,
			ProductDepartmentName,
			LOBCode,
			LOBName,
			InceptionDate,
			ExpiryDate,
			ClaimMasterRef,
			ClaimName,
			AllocationStatus,
			OriginalCurrencyCode,
			OurRef,
			CededPolicyType,
			CededPolicyTypeName,
			AuditNo,
			OtherRef,
			PolicyNumber,
			TransactionType,
			TransactionGroup,
			DueDate,
			EntryDate,
			TransactionDate,
			ParticipantCode,
			ParticipantName,
			BalanceOriginal,
			Balance,
			Premium,
			CededPremium,
			Commission,
			NumberOfDaysAged,
			AmountAllocatedPostDate,
			Aged0030,
			Aged3160,
			Aged6190,
			Aged91120,
			Aged121150,
			Aged0151,
			MonthEndDate
		)
			SELECT 
				CONVERT(VARCHAR(50), BLCNCD) AS IssuingCompanyCode ,
				CONVERT(VARCHAR(50), BLMABN) COLLATE Latin1_General_CI_AI BranchCode ,
				CONVERT(VARCHAR(50), usb.BranchName) COLLATE Latin1_General_CI_AI BranchName ,
				CONVERT(VARCHAR(50), BLOZCD) COLLATE Latin1_General_CI_AI MajorAccType ,
				CONVERT(VARCHAR(50), BQS5TX) COLLATE Latin1_General_CI_AI MajorAccTypeText ,
				CONVERT(VARCHAR(50), BLO0CD) COLLATE Latin1_General_CI_AI MinorAcctType ,
				CONVERT(VARCHAR(50), E5SQTX) COLLATE Latin1_General_CI_AI Period ,
				CASE WHEN E5RXST = '1' THEN 'Cash'
						WHEN E5RXST = '2' THEN 'Journal'
						WHEN E5RXST = '3' THEN 'Premium'
						WHEN E5RXST = '4' THEN 'Claim'
						ELSE ''
				END AS JournalType ,
				'20' + SUBSTRING(E5SQTX, 1, 2) + '/' + RIGHT(E5SQTX, 2) COLLATE Latin1_General_CI_AI AccountingPeriod ,
				CONVERT(VARCHAR(50), BLMHCD) COLLATE Latin1_General_CI_AI AccountCode ,
				CONVERT(VARCHAR(50), E5N1CD) COLLATE Latin1_General_CI_AI CompanyCode ,
				REPLACE(CONVERT(VARCHAR(50), ISNULL(Company.NANANM, '')),',','') COLLATE Latin1_General_CI_AI CompanyName ,
				CONVERT(VARCHAR(50), mpd.PLCY_PROD_DEPT_CD) COLLATE Latin1_General_CI_AI ProductDepartmentCode ,
				CONVERT(VARCHAR(50), mpd.PLCY_PROD_DEPT_NAME) COLLATE Latin1_General_CI_AI ProductDepartmentName ,
				CONVERT(VARCHAR(50), mpd.PLCY_LOB_CD) COLLATE Latin1_General_CI_AI LOBCode ,
				CONVERT(VARCHAR(50), mpd.PLCY_LOB_NAME) COLLATE Latin1_General_CI_AI LOBName ,
				CONVERT(DATETIME, EDW_staging.dbo.udfOconv(MAICDT)) InceptionDate ,
				CONVERT(DATETIME, EDW_staging.dbo.udfOconv(MAEKDT)) ExpiryDate ,
				CONVERT(VARCHAR(50), ISNULL(FAFAMR, '')) COLLATE Latin1_General_CI_AI ClaimMasterRef ,
				REPLACE(CONVERT(VARCHAR(50), ISNULL(FAFATL, '')),',','') COLLATE Latin1_General_CI_AI ClaimName ,
				CASE WHEN E5TARI = '1' THEN 'Fully Unallocated'
						WHEN E5TARI = '2' THEN 'Fully Allocated'
						WHEN E5TARI = '3' THEN 'Partially Allocated'
						WHEN E5TARI = '4' THEN 'Provisionally Allocated'
						WHEN E5TARI = '5' THEN 'Pre-allocated'
				END AllocationStatus ,
				CONVERT(VARCHAR(50), ORIG_CURR_CD) COLLATE Latin1_General_CI_AI OriginalCurrencyCode ,
				REPLACE(CONVERT(VARCHAR(50), E5TAQR),',','') COLLATE Latin1_General_CI_AI OurRef ,
				CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_CD, '')) COLLATE Latin1_General_CI_AI CededPolicyType ,
				CONVERT(VARCHAR(50), ISNULL(mpr.PLCY_TYPE_NAME, '')) COLLATE Latin1_General_CI_AI CededPolicyTypeName ,
				CONVERT(VARCHAR(50), E5TAQV) COLLATE Latin1_General_CI_AI AuditNo ,
				REPLACE(CONVERT(VARCHAR(50), E5TAQS),',','') COLLATE Latin1_General_CI_AI OtherRef ,
				CONVERT(VARCHAR(50), LTRIM(RTRIM(maporf))) COLLATE Latin1_General_CI_AI PolicyNumber ,
				CONVERT(VARCHAR(50), E5TRRF) COLLATE Latin1_General_CI_AI TransactionType ,
				CASE WHEN E5TRRF IN ( 'CSH', 'JNL' ) THEN '02 Cash/Journal'
						ELSE '01 Insurance'
				END AS TransactionGroup ,
				CONVERT(DATETIME, EDW_staging.dbo.udfOconv(E5SIDT)) DueDate ,
				CONVERT(DATETIME, EDW_staging.dbo.udfOconv(E5DJD1)) EntryDate ,
				CONVERT(DATETIME, EDW_staging.dbo.udfOconv(E5FGTD)) TransactionDate ,
				CONVERT(VARCHAR(50), E5S1NC) COLLATE Latin1_General_CI_AI ParticipantCode ,
				REPLACE(ISNULL(partname.NANANM, ''),',','') AS ParticipantName ,
				E5TARC - E5TARH - E5E5A7
				+ ( CASE WHEN allocs.allocamtORIG IS NOT NULL THEN allocs.allocamtORIG
							ELSE 0
					END ) BalanceOriginal ,
				E5TARB - E5TARG - E5E5AB - E5E5A9
				+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL THEN allocs.allocamtUSD
							ELSE 0
					END ) Balance ,
				ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' )
							THEN E5TARB - E5TARG - E5E5AB - E5E5A9
							ELSE prm.premium
						END, 0) AS Premium ,
				ISNULL(CASE WHEN LTRIM(RTRIM(E5TRRF)) IN ( 'CLM', 'LAE' ) THEN 0
							ELSE prm.premium
						END, 0) AS CededPremium ,
				ISNULL(comms.commission, 0) AS Commission ,
				DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT), @monthEndDate) + 1 NumberOfDaysAged ,
				CASE WHEN allocs.allocamtUSD IS NOT NULL THEN allocs.allocamtUSD
						ELSE 0
				END AS AmountAllocatedPostDate ,
				CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default = '01/01/1900'
							OR DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
										@monthEndDate) + 1 <= 30
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
							+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
									THEN allocs.allocamtUSD
									ELSE 0
								END )
						ELSE 0
				END AS Aged0030 ,
				CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
							AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
										@monthEndDate) + 1 BETWEEN 31
															AND     60
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
							+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
									THEN allocs.allocamtUSD
									ELSE 0
								END )
						ELSE 0
				END AS Aged3160 ,
				CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
							AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
										@monthEndDate) + 1 BETWEEN 61
															AND     90
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
							+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
									THEN allocs.allocamtUSD
									ELSE 0
								END )
						ELSE 0
				END AS Aged6190 ,
				CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
							AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
										@monthEndDate) + 1 BETWEEN 91
															AND     120
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
							+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
									THEN allocs.allocamtUSD
									ELSE 0
								END )
						ELSE 0
				END AS Aged91120 ,
				CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
							AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
										@monthEndDate) + 1 BETWEEN 121
															AND     150
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
							+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
									THEN allocs.allocamtUSD
									ELSE 0
								END )
						ELSE 0
				END AS Aged121150 ,
				CASE WHEN EDW_staging.dbo.udfOconv(E5SIDT) collate database_default <> '01/01/1900'
							AND DATEDIFF(day, EDW_staging.dbo.udfOconv(E5SIDT),
										@monthEndDate) + 1 > 150
						THEN E5TARB - E5TARG - E5E5AB - E5E5A9
							+ ( CASE WHEN allocs.allocamtUSD IS NOT NULL
									THEN allocs.allocamtUSD
									ELSE 0
								END )
						ELSE 0
				END AS Aged0151,
				@monthEndDate AS MonthEndDate 
		--	INTO Sandbox.dbo.LOOKUP_GNS_AGEDOUT
			FROM    AW_SRC.genius_extract.ZSE5DF00_StatisticsPosting
					LEFT OUTER JOIN AW_SRC.genius_extract.ZSE0DF00_StatisticsHeader ON e0e0cd = e5e0cd
					LEFT OUTER JOIN AW_SRC.genius_extract.ZABLDF00_AccountMaster ON BLMPNB = E5MPNB
					LEFT OUTER JOIN AW_SRC.genius_extract.ZABQDF00_MajorAccountType ON BLOZCD = BQOZCD
					LEFT OUTER JOIN AW_SRC.genius_extract.ZABRDF00_MinorAccountType ON BLO0CD = BRO0CD
					LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name Company ON E5N1CD = Company.NANACD
					LEFT OUTER JOIN AW_SRC.genius_extract.ZNNADF00_Name partname ON E5S1NC = partname.NANACD
					LEFT OUTER JOIN ( SELECT    M4MINB ,
												M4MQNB ,
												M4CNCD company ,
												M4B314 allocamtUSD ,
												M4B312 allocamtORIG
									  FROM      AW_SRC.genius_extract.ZSM4DF00_StatisticsPostingAmount
									  WHERE     M4B320 > @geniusMonthEnd
									) allocs ON allocs.company = e5cncd
												AND allocs.M4MINB = e5minb
					LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY moc ON moc.OLD_ORIG_CURR_CD = E5M1CD COLLATE database_default
																		  AND moc.END_DATE = '12/31/9999'
					LEFT OUTER JOIN AW_SRC.genius_extract.ZUMADF00_Master ON E5MANU = MAMANU
																		  AND E5MASE = mamase
					LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS premium ,
												E3E0CD ,
												E3E6CD
									  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
									  WHERE     E3AMCD = 'prm'
									  GROUP BY  E3E0CD ,
												E3E6CD
									) prm ON E5E0CD = prm.E3E0CD
											 AND E5E6CD = prm.E3E6CD
					LEFT OUTER JOIN ( SELECT    SUM(E3E3A1) AS commission ,
												E3E0CD ,
												E3E6CD
									  FROM      AW_SRC.genius_extract.ZSE3DF00_StatisticsAmount
												INNER JOIN AW_SRC.genius_extract.ICRUREP_INCASRevenueCode ON IAAMCD = E3AMCD
									  WHERE     IAEXFG = 'Y'
									  GROUP BY  E3E0CD ,
												E3E6CD
									) comms ON E5E0CD = comms.E3E0CD
											   AND E5E6CD = comms.E3E6CD
					LEFT OUTER JOIN edw_staging.dbo._USBranchMappings usb ON usb.Branch = BLMABN
					LEFT OUTER JOIN ( SELECT DISTINCT
												mp.plcy_nbr ,
												PLCY_PROD_DEPT_NAME ,
												plcy_prod_dept_cd ,
												PLCY_LOB_CD ,
												PLCY_LOB_NAME
									  FROM      EDW_PREPROD.dbo.map_policy_direct mp
												INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mp.MSTR_PLCY_CD
									  WHERE     attp.POLICY_SOURCE = 'GENIUS'
									) mpd ON MAPORF COLLATE database_default = mpd.PLCY_NBR
					LEFT OUTER JOIN ( SELECT DISTINCT
												G0E0CD ,
												fafamr ,
												fafatl
									  FROM      AW_SRC.genius_extract.ZKG0DF00_ClaimTransHeader
												LEFT OUTER JOIN AW_SRC.genius_extract.ZKFADF00_ClaimMaster ON g0fano = FAFANO
									) clm ON clm.G0E0CD = E0E0CD
					LEFT OUTER JOIN ( SELECT DISTINCT
												plcy_nbr ,
												plcy_type_name ,
												plcy_type_cd
									  FROM      edw_preprod.dbo.MAP_POLICY_RI
									) mpr ON mpr.plcy_nbr = LTRIM(RTRIM(E5TAQR)) COLLATE database_default
			WHERE   1 = 1
					AND BLOZCD <> 'P&L'
					AND BLO0CD <> 'BNK'
					AND BLMHCD <> 'WOFF'
					AND BLO0CD = 'RI'
					AND E5SQTX <= @accountingPeriod
					AND ( E5TARB - E5TARG - E5E5AB - E5E5A9
						  + ( CASE WHEN allocs.allocamtUSD IS NOT NULL
								   THEN allocs.allocamtUSD
								   ELSE 0
							  END ) ) <> 0


	-- Update MBU and L01
	UPDATE AgedIn 
	SET 
		MBU=L1.MBU,
		L01=l1.L1
	FROM
		EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT AgedIn 
		JOIN EDW_Staging.dbo._USBranchMappings Brch
			ON AgedIn.[Branch Code]=Brch.Branch COLLATE DATABASE_DEFAULT
		JOIN DM_DataStandard.dbo.DirectL1Mapping L1 ON
		AgedIn.[Transaction Insurer Code]=L1.LegalEntityCode COLLATE DATABASE_DEFAULT
		AND Brch.SUNBranch=L1.BranchCode COLLATE DATABASE_DEFAULT
	WHERE 
		AgedIn.MonthEndDate=@monthEndDate

	UPDATE AgedIn 
	SET 
		MBU=L1.MBU,
		L01=l1.L1
	FROM
		EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT AgedIn 
		JOIN DM_DataStandard.dbo.DirectL1Mapping L1 ON
		AgedIn.[Transaction Insurer Code]=L1.LegalEntityCode COLLATE DATABASE_DEFAULT
	WHERE 
		AgedIn.MonthEndDate=@monthEndDate
	AND AgedIn.MBU IS NULL
		

	UPDATE AgedOut 
	SET 
		MBU=L1.MBU,
		L01=L1.L1
	FROM
		EDW_PREPROD.dbo.LOOKUP_GNS_AGEDOUT AgedOut 
		JOIN EDW_Staging.dbo._USBranchMappings Brch
			ON AgedOut.BranchCode=Brch.Branch COLLATE DATABASE_DEFAULT
		JOIN DM_DataStandard.dbo.DirectL1Mapping L1 ON
		AgedOut.IssuingCompanyCode=L1.LegalEntityCode COLLATE DATABASE_DEFAULT
		AND Brch.SUNBranch=L1.BranchCode COLLATE DATABASE_DEFAULT
	WHERE 
		AgedOut.MonthEndDate=@monthEndDate


	UPDATE AgedOut 
	SET 
		MBU=L1.MBU,
		L01=L1.L1
	FROM
		EDW_PREPROD.dbo.LOOKUP_GNS_AGEDOUT AgedOut JOIN
		DM_DataStandard.dbo.DirectL1Mapping L1 ON
		AgedOut.IssuingCompanyCode=L1.LegalEntityCode COLLATE DATABASE_DEFAULT
	WHERE 
		AgedOut.MonthEndDate=@monthEndDate
		AND AgedOut.MBU IS NULL

        
	--update columns for asia singapore 
	--update based on rsda data for existing audit numbers


	UPDATE aged
	SET [Total Unallocated Amount (SGD) All] = case when rda.mbu IN ('asc','AUC','AHC') THEN
												CASE WHEN rda.[RPTCURR1_CD] IN ('SGD','AUD','HKD') 
												THEN aged.[Total Unallocated Amount (Original) All] * rda.[RPTCURR1] 
												WHEN rda.[RPTCURR2_CD]  IN ('SGD','AUD','HKD')
												THEN aged.[Total Unallocated Amount (Original) All] * rda.[RPTCURR2] 
												ELSE 0  End
												ELSE 0 
												END 
		,aged.GD1 = rda.GD1
		,aged.L03 = rda.L03
		,aged.L10 = rda.L10
		,aged.L06 = rda.L06
		,aged.L02 = rda.L02 
	FROM EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT AS aged(nolock)
			JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda(nolock) ON rda.AuditNumber = aged.[Transaction Audit Number]
			AND rda.source_key = 2 
			--AND rda.MBU ='ASC' 
			AND rda.MBU =aged.MBU  
			AND rda.GROSS_RI_OID ='486622' AND ISNULL(rda.is_procede,0)=0
	WHERE --[Transaction Insurer Code] ='awsp'
	--AND 
	MonthEndDate =@monthEndDate   

	--update based on rsdu data for missing audit numbers in rsda

	/* Below code is used to update newly added fields i.e. Broker Type AAO, Reassured Name, and Broker Of Record */
	Update		 aged
	SET			 [Broker Type AAO] = BT.BrokerType
				,[Reassured Name] = LR.[Reassured Name]
				,[Broker Of Record] = BP.BRKR_LEGAL_NM
	FROM		EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT aged(nolock)
	JOIN		EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rda(nolock) 
	ON			rda.AuditNumber = aged.[Transaction Audit Number]
	AND			rda.source_key = 2 
	AND			rda.MBU ='ASC' 
	AND			rda.GROSS_RI_OID ='486622' 
	AND			ISNULL(rda.is_procede,0)=0
	LEFT JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT PD(nolock) 
    ON			PD.BE_ID = rda.DIRECT_MSTR_PLCY_OID
	LEFT JOIN	EDW_PREPROD.dbo.ATT_BRKR_EDW BP(nolock)
    ON			BP.BE_ID = PD.BRKR
    LEFT JOIN	EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE BT(nolock)
    ON			BT.CompanyCode = BP.BRKR_CD
	LEFT JOIN	EDW_PREPROD.dbo.LOOKUP_REASSURED LR(nolock)
    ON			LR.[Reassured Code] = PD.REASSRD_CODE
	WHERE		[Transaction Insurer Code] ='awsp'
	AND			MonthEndDate = @monthEndDate
	AND			aged.MBU ='ASC'

	/* Below code is used to update newly added fields i.e. Broker Type AAO, Reassured Name, and Broker Of Record for null records from 'EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING' */
	Update		 aged
	SET			 [Broker Type AAO] = BT.BrokerType
				,[Reassured Name] = LR.[Reassured Name]
				,[Broker Of Record] = BP.BRKR_LEGAL_NM
	FROM		EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT aged(nolock)
	JOIN		(
					SELECT 
								 rdu.AUDIT_NBR
								,DIRECT_MSTR_PLCY_OID
					FROM		EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu(nolock)
					WHERE		rdu.source_key = 2
					AND			rdu.MBU ='ASC'
					AND			rdu.GROSS_RI_OID ='486622'
					AND			ISNULL(rdu.is_procede,0)=0
					AND			rdu.TRANSACTION_AMOUNT <> 0
				) AS rdu
	ON			rdu.AUDIT_NBR = aged.[Transaction Audit Number]
	LEFT JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT PD(nolock)
    ON			PD.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
	LEFT JOIN	EDW_PREPROD.dbo.ATT_BRKR_EDW BP(nolock)
    ON			BP.BE_ID = PD.BRKR
    LEFT JOIN	EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE BT(nolock)
    ON			BT.CompanyCode = BP.BRKR_CD
	LEFT JOIN	EDW_PREPROD.dbo.LOOKUP_REASSURED LR(nolock)
    ON			LR.[Reassured Code] = PD.REASSRD_CODE
	WHERE		[Transaction Insurer Code] ='awsp'
	AND			MonthEndDate = @monthEndDate
	AND			aged.MBU ='ASC'
	AND			[Broker Of Record] IS NULL

		UPDATE aged
	SET [Total Unallocated Amount (SGD) All] = case when aged.mbu='asc' 
														THEN aged.[Total Unallocated Amount (Original) All]* r.rptcurr1 
													when aged.mbu='AUC' 	 THEN aged.[Total Unallocated Amount (Original) All]* r.rptcurr2 
													when aged.mbu='AHC' 	 THEN aged.[Total Unallocated Amount (Original) All]* r.rptcurr3 
														ELSE 0 END 
		 ,aged.GD1 = r.GD1
		,aged.L03 = r.L03
		,aged.L10 = r.L10
		,aged.L06 = r.L06
		,aged.L02 = r.L02 
	FROM EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT AS aged(nolock)
			JOIN  ( SELECT rdu.AUDIT_NBR,rdu.MBU,L01 ,MAX(CASE WHEN rdu.[RPTCURR1_CD] = 'SGD' 
											THEN rdu.[RPTCURR1] 
											WHEN rdu.[RPTCURR2_CD] = 'SGD' 
											THEN rdu.[RPTCURR2] 
											ELSE 0 END) AS rptcurr1 ,MAX(CASE WHEN rdu.[RPTCURR1_CD] = 'AUD' 
											THEN rdu.[RPTCURR1] 
											WHEN rdu.[RPTCURR2_CD] = 'AUD' 
											THEN rdu.[RPTCURR2] 
											ELSE 0 END) AS rptcurr2 ,MAX(CASE WHEN rdu.[RPTCURR1_CD] = 'HKD' 
											THEN rdu.[RPTCURR1] 
											WHEN rdu.[RPTCURR2_CD] = 'HKD' 
											THEN rdu.[RPTCURR2] 
											ELSE 0 END) AS rptcurr3 
										,MAX(rdu.L03)L03,MAX(rdu.GD1)GD1,MAX(rdu.L10)L10,MAX(rdu.L06)L06,MAX(rdu.L02)L02
					FROM  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu(nolock)
					WHERE rdu.source_key = 2 --AND rdu.MBU ='ASC' 
					AND rdu.GROSS_RI_OID ='486622' AND ISNULL(rdu.is_procede,0)=0
					AND rdu.TRANSACTION_AMOUNT <>0
					GROUP BY rdu.AUDIT_NBR,rdu.MBU,L01 ) AS r ON r.AUDIT_NBR = aged.[Transaction Audit Number] AND r.MBU =aged.MBU  
	WHERE --[Transaction Insurer Code] ='awsp'
	--AND 
	MonthEndDate =@monthEndDate  ---AND aged.MBU ='ASC'
	AND aged.GD1 IS NULL; 
	 
	--update SGD and USD Reval

	
	DECLARE @mnthend varchar(10) 
	SELECT @mnthend = CAST(YEAR(@monthEndDate) AS  VARCHAR(10))+'/'+CAST(FORMAT(@monthEndDate,'MM') AS VARCHAR(10))

	;WITH _all_fxrates
	AS
	(
	Select DISTINCT 
	ExchangeRateDate AS ExchangeRateDate,
	CurrencyCode AS CurrencyCode,
	ExchangeRate AS ExchangeRate,
	CurrencyDescription AS CurrencyDescription, 
	ISOCode AS ISOCode, 
	DAY_ AS DAY_

	From [EDW_PREPROD].dbo.LOOKUP_GENIUS_CURRENCYRATES as LOOKUP_GENIUS_CURRENCYRATES

	LEFT JOIN [EDW_PREPROD].dbo.MAP_ORIGINAL_CURRENCY 
	on MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD=LOOKUP_GENIUS_CURRENCYRATES.ISOCode

	LEFT JOIN [EDW_PREPROD].dbo.MAP_TIME MAP_TIME 
	on  REPLACE([MONTH_CODE], 'M', '/') COLLATE Latin1_General_CI_AI  = ExchangeRateDate 
	WHERE ExchangeRateDate = @mnthend and DAY_ = '$NOOID'

	)
	,
	_rpt_fxrate
	AS
	(
	SELECT 
	CurrencyCode AS CurrencyCode,
	ExchangeRate AS ExchangeRateM,
	DAY_ AS DAY_,
	CASE WHEN LOOKUP_GENIUS_CURRENCYRATES.CurrencyCode='SGD' THEN 'ASC' ELSE 'AHC' END AS MBU
	From [EDW_PREPROD].dbo.LOOKUP_GENIUS_CURRENCYRATES as LOOKUP_GENIUS_CURRENCYRATES
	left outer join [EDW_PREPROD].dbo.MAP_ORIGINAL_CURRENCY 
	on MAP_ORIGINAL_CURRENCY.ORIG_CURR_CD=LOOKUP_GENIUS_CURRENCYRATES.ISOCode

	left outer join [EDW_PREPROD].dbo.MAP_TIME MAP_TIME 
	on  REPLACE([MONTH_CODE], 'M', '/') COLLATE Latin1_General_CI_AI  = ExchangeRateDate 	where ExchangeRateDate= @mnthend
	and DAY_ = '$NOOID'
	and CurrencyCode IN ('SGD','HKD')
	)
	UPDATE  aged 
	SET [USD (Aftreval)] = aged.[Total Unallocated Amount (Original) All]*a.ExchangeRate ,  
			[SGD (MAS)]  = (aged.[Total Unallocated Amount (Original) All]*a.ExchangeRate)/s.ExchangeRateM  
	FROM  EDW_PREPROD.dbo.LOOKUP_GNS_AGEDIN_TEST_AT AS aged
				JOIN (_all_fxrates  A  
		CROSS JOIN _rpt_fxrate s) ON aged.[Original Currency Code] = a.ISOCode AND S.MBU = aged.MBU
	WHERE aged.MonthEndDate =@monthEndDate
	--AND aged.[Transaction Insurer Code] ='awsp'  AND aged.MBU ='ASC'



/*
	INSERT	INTO EDW_PREPROD.dbo.LOOKUP_GNS_AGEDOUT
	SELECT	*
	FROM	Sandbox.dbo.LOOKUP_GNS_AGEDOUT
*/
---- =================================== Table build ends

		/*Gather info for etl_controller*/
			
		SET		@vn_last_processed_event_id  =  SCOPE_IDENTITY()
		SELECT  @vn_max_event_id  =  ISNULL(@vn_last_processed_event_id,
		                                 @vn_max_event_id)

		SET @vs_user_message  =  'Final tables AGEDIN and AGEDOUT for ' + @vsAccountingPeriod + ' have been updated'

	ENDPROC:

		SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP
                                         
		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller 
				@ps_process_name  =  @vs_process_name,
				@pn_rows_processed  =  @vn_rows_processed,
				@pdt_data_datetime  =  @vdt_data_datetime,
				@pdt_process_start_datetime  =  @vdt_process_start_datetime,
				@pdt_process_end_datetime  =  @vdt_process_end_datetime,
				@pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
				@pn_max_processed_event_id  =  @vn_max_event_id						
						
		COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        SET @vs_user_message  =  'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name  =  @vs_process_name,
            @pn_rows_processed  =  @vn_rows_processed,
            @pdt_process_start_datetime  =  @vdt_process_start_datetime,
            @pdt_data_datetime  =  @vdt_data_datetime,
            @pdt_process_end_datetime  =  @vdt_process_end_datetime,
            @pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
            @pn_max_processed_event_id  =  @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name  =  @vs_process_name,
            @object_name  =  @vs_object_name, @user_message  =  @vs_user_message,
            @status  =  0, @remedy  =  'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message  =  ERROR_MESSAGE() ;
        SET @vn_error_severity  =  ERROR_SEVERITY() ;
        SET @vn_error_state  =  ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

