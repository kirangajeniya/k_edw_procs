-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_Company


--4 minute runtime
CREATE   PROCEDURE  [Genius].[usp_load_Company]
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		04/03/2020	CDA				Created the stored proc
**		11/03/2025	Vitaliy Gr.		DENG-270 Move columns N8AT04 and N8AT05 from [kalido].[att_brkr]
**								
**************************************************************************************************/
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

	/* Start of Logic */
	
	-- company loader
	
                TRUNCATE TABLE EDW_Staging.Genius.tmp_Company8;

	
	-- 1. Load company detail

                DECLARE @Company1 TABLE
                    (
                      [NCNACD] [CHAR](8) PRIMARY KEY ,
                      [NCEDSQ] [DECIMAL](3, 0) NULL ,
                      [NCLHNM] [CHAR](50) NOT NULL ,
                      [NCADNM] [CHAR](50) NOT NULL ,
                      [NCSTDT] [DECIMAL](7, 0) NOT NULL
                    );
                INSERT  INTO @Company1
--tmp_Company1
                        SELECT  tbl1.NCNACD ,
                                tbl1.NCEDSQ ,
                                cd.NCLHNM ,
                                cd.NCADNM ,
                                CASE WHEN cd.NCSTDT = '400101' THEN '1010101'
                                     ELSE cd.NCSTDT
                                END AS ncstdt
                        FROM    SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail cd
                                INNER JOIN ( SELECT NCNACD ,
                                                    MAX(NCEDSQ) AS NCEDSQ
                                             FROM   SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail
                                             WHERE  ( NCNQSQ = N'001' )
                                                    AND NCNACD <> ''
                                             GROUP BY NCNACD
                                           ) tbl1 ON tbl1.NCNACD = cd.NCNACD
                                                     AND tbl1.NCEDSQ = cd.NCEDSQ
                        WHERE   ( cd.NCNQSQ = N'001' )
                                AND cd.NCNACD <> '';
	
                DECLARE @Company2 TABLE
                    (
                      [N8NACD] [VARCHAR](8) PRIMARY KEY ,
                      [N8AT04] [VARCHAR](15) NULL ,
                      [N8AT05] [VARCHAR](15) NULL ,
                      [N8AT07] [VARCHAR](41) NULL ,
                      [N8AT08] [VARCHAR](41) NULL ,
                      [N8AT70] [VARCHAR](3) NULL ,
                      [N8AT71] [VARCHAR](41) NULL ,
                      [N8AT72] [VARCHAR](41) NULL
                    );
				
	-- 2. Load additional detail
                INSERT  INTO @Company2
                        SELECT DISTINCT
                                t1.*
                        FROM    ( SELECT    LTRIM(RTRIM(N8NACD)) AS N8NACD ,
                                            LTRIM(RTRIM(N8AT04)) AS N8AT04 ,
                                            LTRIM(RTRIM(N8AT05)) AS N8AT05 ,
                                            LTRIM(RTRIM(N8AT07)) AS N8AT07 ,
                                            LTRIM(RTRIM(N8AT08)) AS N8AT08 ,
                                            LTRIM(RTRIM(N8AD70)) AS N8AT70 ,
                                            LTRIM(RTRIM(N8AD71)) AS N8AT71 ,
                                            LTRIM(RTRIM(N8AD72)) AS N8AT72
                                  FROM      SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails
                                  WHERE     ( ( CONVERT(VARCHAR(10), N8AT01)
                                                + CONVERT(VARCHAR(10), N8NACD) ) IN (
                                              SELECT    CONVERT(VARCHAR(10), MAX(N8AT01))
                                                        + CONVERT(VARCHAR(10), N8NACD)
                                              FROM      SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails COPY
								-- added by TQ Aug-11-2015 restrict to assureds
                                              WHERE     ( N8NUCD = 'ASD'
                                                          AND LTRIM(RTRIM(N8AT04))
                                                          + LTRIM(RTRIM(N8AT05))
                                                          + LTRIM(RTRIM(N8AT07))
                                                          + LTRIM(RTRIM(N8AT08))
                                                          + LTRIM(RTRIM(N8AD70))
                                                          + LTRIM(RTRIM(N8AD71))
                                                          + LTRIM(RTRIM(N8AD72)) <> '0.000.000.000.00'
                                                        )
                                                        AND ( N8NUCD = 'ASD'
                                                              AND LTRIM(RTRIM(N8AT04))
                                                              + LTRIM(RTRIM(N8AT05))
                                                              + LTRIM(RTRIM(N8AT07))
                                                              + LTRIM(RTRIM(N8AT08))
                                                              + LTRIM(RTRIM(N8AD70))
                                                              + LTRIM(RTRIM(N8AD71))
                                                              + LTRIM(RTRIM(N8AD72)) <> '0000000001.000.000.000.00'
                                                            )
                                              GROUP BY  N8NACD ) )
                                ) t1;           

                DECLARE @Company3 TABLE
                    (
                      [NZNACD] [VARCHAR](8) PRIMARY KEY ,
                      [NZADCD] [VARCHAR](41) NULL
                    );
	
	-- 3. Load name to address
                INSERT  INTO @Company3
                        SELECT --DISTINCT 
                                LTRIM(RTRIM(NZNACD)) AS NZNACD ,
                                LTRIM(RTRIM(MAX(NZADCD))) AS NZADCD
	--into EDW_Staging.Genius.tmp_Company3
                        FROM    SRC_GENIUS_DB.dbo.ZNNZDF00_NametoAddress
                        WHERE   ( NZADFG = '1' )
                        GROUP BY NZNACD;
	
	
                DECLARE @Company4 TABLE
                    (
                      [AQADCD] [VARCHAR](41) PRIMARY KEY ,
                      [AQADLC] [VARCHAR](42) NULL ,
                      [AQA1CD] [VARCHAR](5) NULL ,
                      [AQA2CD] [VARCHAR](5) NULL ,
                      [AQA3CD] [VARCHAR](5) NULL
                    );
	-- 4. Load address header
                INSERT  INTO @Company4
                        SELECT  LTRIM(RTRIM(AQADCD)) AS AQADCD ,
                                LTRIM(RTRIM(AQADLC)) AS AQADLC ,
                                LTRIM(RTRIM(AQA1CD)) AS AQA1CD ,
                                LTRIM(RTRIM(AQA2CD)) AS AQA2CD ,
                                LTRIM(RTRIM(AQA3CD)) AS AQA3CD
	--INTO edw_staging.Genius.tmp_Company4
                        FROM    SRC_GENIUS_DB.dbo.ZNAQDF00_AddressHeader;

	-- 5. Load postal address
	
                DECLARE @Company5 TABLE
                    (
                      [ADADCD] [VARCHAR](41) PRIMARY KEY ,
                      [ADQIAZ] [VARCHAR](15) NULL ,
                      [ADTEA2] [VARCHAR](25) NULL ,
                      [ADHFAZ] [VARCHAR](25) NULL ,
                      [ADHXAZ] [VARCHAR](25) NULL ,
                      [ADADL1] [VARCHAR](42) NULL ,
                      [ADADL2] [VARCHAR](42) NULL ,
                      [ADADL3] [VARCHAR](42) NULL ,
                      [ADADL4] [VARCHAR](42) NULL ,
                      [ADADL5] [VARCHAR](42) NULL ,
                      [ADMLA2] [VARCHAR](25) NULL
                    );
	-- 7/7/2008 - added ADMLA2 (email address)
                INSERT  INTO @Company5
                        SELECT  LTRIM(RTRIM(ADADCD)) AS ADADCD ,
                                LTRIM(RTRIM(ADQIAZ)) AS ADQIAZ ,
                                LTRIM(RTRIM(ADTEA2)) AS ADTEA2 ,
                                LTRIM(RTRIM(ADHFAZ)) AS ADHFAZ ,
                                LTRIM(RTRIM(ADHXAZ)) AS ADHXAZ ,
                                LTRIM(RTRIM(ADADL1)) AS ADADL1 ,
                                LTRIM(RTRIM(ADADL2)) AS ADADL2 ,
                                LTRIM(RTRIM(ADADL3)) AS ADADL3 ,
                                LTRIM(RTRIM(ADADL4)) AS ADADL4 ,
                                LTRIM(RTRIM(ADADL5)) AS ADADL5 ,
                                LTRIM(RTRIM(ADMLA2)) AS ADMLA2 
	--into edw_staging.dbo.tmp_Company5
                        FROM    SRC_GENIUS_DB.dbo.ZNADDF00_PostalAddress;

	CREATE TABLE #tmp_Company6_CoArea(	
		[NZNACD] [varchar](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[NZADCD] [varchar](41) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AQADCD] [varchar](41) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AQADLC] [varchar](42) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AQA1CD] [varchar](5) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AQA2CD] [varchar](5) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[AQA3CD] [varchar](5) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADADCD] [varchar](41) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADQIAZ] [varchar](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADTEA2] [varchar](25) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADHFAZ] [varchar](25) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADHXAZ] [varchar](25) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADADL1] [varchar](42) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADADL2] [varchar](42) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADADL3] [varchar](42) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADADL4] [varchar](42) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADADL5] [varchar](42) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[ADMLA2] [varchar](25) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8NACD] [varchar](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8AT04] [varchar](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8AT05] [varchar](15) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8AT07] [varchar](41) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8AT08] [varchar](41) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8AT70] [varchar](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8AT71] [varchar](41) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
		[N8AT72] [varchar](41) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
	)

	-- 6. Load 3,4,5 and 2 into CoArea
                INSERT  INTO #tmp_Company6_CoArea
                        SELECT  NZNACD ,
                                NZADCD ,
                                AQADCD ,
                                AQADLC ,
                                AQA1CD ,
                                AQA2CD ,
                                AQA3CD ,
                                ADADCD ,
                                ADQIAZ ,
                                ADTEA2 ,
                                ADHFAZ ,
                                ADHXAZ ,
                                ADADL1 ,
                                ADADL2 ,
                                ADADL3 ,
                                ADADL4 ,
                                ADADL5 ,
                                ADMLA2 ,
                                N8NACD ,
                                N8AT04 ,
                                N8AT05 ,
                                N8AT07 ,
                                N8AT08 ,
                                N8AT70 ,
                                N8AT71 ,
                                N8AT72
                        FROM    @Company5 C5 ---EDW_Staging.Genius.tmp_Company5 tmp_Company5 
                                RIGHT OUTER JOIN @Company3 C3 --EDW_Staging.Genius.tmp_Company3 tmp_Company3 
                                ON C3.NZADCD = C5.ADADCD
                                LEFT OUTER JOIN @Company4 C4 --EDW_Staging.Genius.tmp_Company4 tmp_Company4 
                                ON C3.NZADCD = C4.AQADCD
                                LEFT OUTER JOIN @Company2 C2 --EDW_Staging.Genius.tmp_Company2 tmp_Company2 
                                ON C3.NZNACD = C2.N8NACD;
								
								
	-- 7. Load Name Details	
		
		-- 7. Load Name Details	
		
                MERGE EDW_Staging.Genius.map_company_flag_type AS target
                USING
                    ( SELECT DISTINCT
                                MEBRNC AS company_code ,
                                'BrokerFlag' AS flag_type
                      FROM      SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                      UNION ALL
                      SELECT DISTINCT
                                MECNCD AS company_code ,
                                'InsurerFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                      UNION ALL
                      SELECT DISTINCT
                                MEPNSN AS company_code ,
                                'AssuredFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement
                      UNION ALL
                      SELECT DISTINCT
                                NINACD AS company_code ,
                                'RSCBrokerFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
                      WHERE     NINUCD = 'RSO'
                                AND NINIMS = N'1'
                      UNION ALL
                      SELECT DISTINCT
                                E0E0N2 AS company_code ,
                                'OriginalBrokerFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader
                      UNION ALL
                      SELECT DISTINCT
                                NINACD AS company_code ,
                                'ReassuredFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
                      WHERE     NINITP = '9'
                                AND NINIMS = 1
                      UNION ALL
                      SELECT    'CaptiveF' ,
                                'CaptiveFlag'
                      UNION ALL
                      SELECT DISTINCT
                                SPSPPN AS company_code ,
                                'ParticipantFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZUSPDF00_Participation
                      WHERE     ( SPSPPN <> N'' )
                      UNION ALL
                      SELECT DISTINCT
                                FAFACC AS company_code ,
                                'ClaimantFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                      UNION ALL
                      SELECT DISTINCT
                                FAFAIN AS company_code ,
                                'CLM_AssuredFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                      UNION ALL
                      SELECT DISTINCT
                                FAFALB AS company_code ,
                                'CLM_LossBrokerFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster
                      UNION ALL
                      SELECT DISTINCT
                                company_code ,
                                'PayeeFlag'
                      FROM      ( SELECT DISTINCT
                                            G0G0PY AS company_code
                                  FROM      SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader
                                  UNION
                                  SELECT DISTINCT
                                            E5G0PY AS company_code
                                  FROM      SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                                ) t1
                      UNION ALL
                      SELECT DISTINCT
                                M4CNCD AS company_code ,
                                'SettlementFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZSM4DF00_StatisticsPostingAmount
                      UNION ALL
                      SELECT DISTINCT
                                E5BRNC AS company_code ,
                                'TransactionBrokerFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                      WHERE     ( E5BRNC <> '' )
                      UNION ALL
                      SELECT DISTINCT
                                E5CNCD AS company_code ,
                                'TransactionInsurerFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                      UNION ALL
                      SELECT DISTINCT
                                E5N1CD AS company_code ,
                                'TransactionAssuredFlag'
                      FROM      SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
                      UNION ALL
                      SELECT DISTINCT
                                LDDCMP AS company_code ,
                                'ULCarrierFlag'
                      FROM      SRC_GENIUS_DB.dbo.CAELDF00
                    ) AS source ( Company_Code, Flag_Type )
                ON ( target.company_code = source.Company_Code
                     AND target.flag_type = source.Flag_Type
                   )
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT ( company_code ,
                             flag_type
                           )
                    VALUES ( source.Company_Code ,
                             source.Flag_Type
                           )
                WHEN NOT MATCHED BY SOURCE THEN
                    DELETE;
				
				CREATE TABLE #tmp_Company7(
					  [NANACD] [varchar](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
					  [NANANM] [varchar](50) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
					  [BrokerFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [InsurerFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [AssuredFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [RSCBrokerFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [OriginalBrokerFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [CaptiveFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [ReassuredFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [ParticipantFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [ClaimantFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [CLM_AssuredFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [CLM_LossBrokerFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [PayeeFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [SettlementFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [TransactionBrokerFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [TransactionInsurerFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [TransactionAssuredFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
					  [ULCarrierFlag] [varchar](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)

	
                INSERT  INTO #tmp_Company7
                        ( [NANACD] ,
                          [NANANM] ,
                          [BrokerFlag] ,
                          [InsurerFlag] ,
                          [AssuredFlag] ,
                          [RSCBrokerFlag] ,
                          [OriginalBrokerFlag] ,
                          [CaptiveFlag] ,
                          [ReassuredFlag] ,
                          [ParticipantFlag] ,
                          [ClaimantFlag] ,
                          [CLM_AssuredFlag] ,
                          [CLM_LossBrokerFlag] ,
                          [PayeeFlag] ,
                          [SettlementFlag] ,
                          [TransactionBrokerFlag] ,
                          [TransactionInsurerFlag] ,
                          [TransactionAssuredFlag] ,
                          [ULCarrierFlag]
                        )
                        SELECT  NANACD ,
                                NANANM ,
                                CASE WHEN [BrokerFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [InsurerFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [AssuredFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [RSCBrokerFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [OriginalBrokerFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [CaptiveFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [ReassuredFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [ParticipantFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [ClaimantFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [CLM_AssuredFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [CLM_LossBrokerFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [PayeeFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [SettlementFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [TransactionBrokerFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [TransactionInsurerFlag] = 1
                                     THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [TransactionAssuredFlag] = 1
                                     THEN 'Y'
                                     ELSE 'N'
                                END ,
                                CASE WHEN [ULCarrierFlag] = 1 THEN 'Y'
                                     ELSE 'N'
                                END
                        FROM    ( SELECT    LTRIM(RTRIM(NANACD)) AS NANACD ,
                                            LTRIM(RTRIM(NANANM)) AS NANANM ,
                                            flag_type ,
                                            CASE WHEN flag_type IS NULL THEN 0
                                                 ELSE 1
                                            END AS Indicator
                                  FROM      SRC_GENIUS_DB.dbo.ZNNADF00_Name
                                            LEFT JOIN EDW_Staging.Genius.map_company_flag_type ON company_code = NANACD
                                ) p PIVOT
( COUNT(Indicator) FOR flag_type IN ( [BrokerFlag], [InsurerFlag],
                                      [AssuredFlag], [RSCBrokerFlag],
                                      [OriginalBrokerFlag], [CaptiveFlag],
                                      [ReassuredFlag], [ParticipantFlag],
                                      [ClaimantFlag], [CLM_AssuredFlag],
                                      [CLM_LossBrokerFlag], [PayeeFlag],
                                      [SettlementFlag],
                                      [TransactionBrokerFlag],
                                      [TransactionInsurerFlag],
                                      [TransactionAssuredFlag],
                                      [ULCarrierFlag] ) ) AS pvt
                        ORDER BY pvt.NANACD;
	-- 8. Load 7 and 1 and 6 together into STG_CBE_Company
	
                INSERT  INTO [EDW_Staging].Genius.[tmp_Company8]
                        ( [CompanyCode] ,
                          [CompanyName] ,
                          [LegalName] ,
                          [AddressName] ,
                          [DomicileRegion] ,
                          [DomicileCountry] ,
                          [DomicileState] ,
                          [Address] ,
                          [PostalCode] ,
                          [Fortune500] ,
                          [NAIC] ,
                          [MarketCapital] ,
                          [AnnualRevenue] ,
                          [DunnandBradstreetNumber] ,
                          [PhoneNumber] ,
                          [FaxNumber] ,
                          [EMailAddress] ,
                          [BrokerFlag] ,
                          [InsurerFlag] ,
                          [AssuredFlag] ,
                          [RSCBrokerFlag] ,
                          [OriginalBrokerFlag] ,
                          [CaptiveFlag] ,
                          [ReassuredFlag] ,
                          [SICCode] ,
                          [ParticipantFlag] ,
                          [DomicileRegionName] ,
                          [DomicileCountryName] ,
                          [DomicileStateName] ,
                          [AddressLine1] ,
                          [AddressLine2] ,
                          [AddressLine3] ,
                          [AddressLine4] ,
                          [AddressLine5] ,
                          [ClaimantFlag] ,
                          [CLM_AssuredFlag] ,
                          [CLM_LossBrokerFlag] ,
                          [PayeeFlag] ,
                          [SettlementFlag] ,
                          [TransactionBrokerFlag] ,
                          [TransactionInsurerFlag] ,
                          [TransactionAssuredFlag] ,
                          [SL_License_No] ,
                          [SLA_Number] ,
                          [TotRevenue] ,
                          [ULCarrierFlag] ,
                          [Zone] ,
                          [Ticker] ,
                          [START_DATE]
                        )
                        SELECT  EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.NANACD,
                                                              'Uncoded') AS CompanyCode ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.NANANM,
                                                              'Uncoded') AS CompanyName ,
                                EDW_Staging.dbo.IsNullOrBlank(Company1.NCLHNM,
                                                              'Uncoded') AS LegalName ,
                                EDW_Staging.dbo.IsNullOrBlank(Company1.NCADNM,
                                                              'Uncoded') AS AddressName ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.AQA1CD,
                                                              'Uncoded') AS DomicileRegion ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.AQA2CD,
                                                              'Uncoded') AS DomicileCountry ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.AQA3CD,
                                                              'Uncoded') AS DomicileState ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.AQADLC,
                                                              'Uncoded') AS Address ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADQIAZ,
                                                              'Uncoded') AS PostalCode ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.N8AT04,
                                                              'Uncoded') AS Fortune500 ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.N8AT05,
                                                              '-9999') AS NAIC ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.N8AT07,
                                                              'Uncoded') AS MarketCapital ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.N8AT08,
                                                              'Uncoded') AS AnnualRevenue ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADHXAZ,
                                                              'Uncoded') AS DunnandBradstreetNumber ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADTEA2,
                                                              'Uncoded') AS PhoneNumber ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADHFAZ,
                                                              'Uncoded') AS FaxNumber ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADMLA2,
                                                              'Uncoded') AS EMailAddress ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.BrokerFlag,
                                                              'Uncoded') AS BrokerFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.InsurerFlag,
                                                              'Uncoded') AS InsurerFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.AssuredFlag,
                                                              'Uncoded') AS AssuredFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.RSCBrokerFlag,
                                                              'Uncoded') AS RSCBrokerFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.OriginalBrokerFlag,
                                                              'Uncoded') AS OriginalBrokerFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.CaptiveFlag,
                                                              'Uncoded') AS CaptiveFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.ReassuredFlag,
                                                              'Uncoded') AS ReassuredFlag ,
                                '-9999' AS SICCode ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.ParticipantFlag,
                                                              'Uncoded') AS ParticipantFlag ,
                                'Uncoded' AS DomicileRegionName ,
                                'Uncoded' AS DomicileCountryName ,
                                'Uncoded' AS DomicileStateName ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADADL1,
                                                              'Uncoded') AS AddressLine1 ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADADL2,
                                                              'Uncoded') AS AddressLine2 ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADADL3,
                                                              'Uncoded') AS AddressLine3 ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADADL4,
                                                              'Uncoded') AS AddressLine4 ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company6_CoArea.ADADL5,
                                                              'Uncoded') AS AddressLine5 ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.ClaimantFlag,
                                                              'Uncoded') AS ClaimantFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.CLM_AssuredFlag,
                                                              'Uncoded') AS CLM_AssuredFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.CLM_LossBrokerFlag,
                                                              'Uncoded') AS CLM_LossBrokerFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.PayeeFlag,
                                                              'Uncoded') AS PayeeFlag ,
                                tmp_Company7.SettlementFlag AS SettlementFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.TransactionBrokerFlag,
                                                              'Uncoded') AS TransactionBrokerFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.TransactionInsurerFlag,
                                                              'Uncoded') AS TransactionInsurerFlag ,
                                EDW_Staging.dbo.IsNullOrBlank(tmp_Company7.TransactionAssuredFlag,
                                                              'Uncoded') AS TransactionAssuredFlag ,
                                -- broker fields
                                tmp_Company6_CoArea.N8AT04 AS SL_License_No ,
                                tmp_Company6_CoArea.N8AT05 AS SLA_Number ,
                                tmp_Company6_CoArea.N8AT72 AS TotRevenue ,
                                tmp_Company7.ULCarrierFlag AS ULCarrierFlag ,
                                ISNULL(zone.BrokerZone, 'Uncoded') AS Zone ,
                                CAST('Uncoded' AS VARCHAR(50)) AS Ticker ,
                                Company1.NCSTDT AS START_DATE
	--into 
		--EDW_Staging.Genius.tmp_Company8
                        FROM    #tmp_Company7 tmp_Company7
                                LEFT OUTER JOIN @Company1 Company1 ON tmp_Company7.NANACD = Company1.NCNACD
                                LEFT OUTER JOIN #tmp_Company6_CoArea tmp_Company6_CoArea ON tmp_Company7.NANACD = tmp_Company6_CoArea.NZNACD
                                LEFT OUTER JOIN EDW_Staging.dbo.map_broker_zone zone ON tmp_Company6_CoArea.AQA3CD = zone.DomicileState;

	-- remove semicolons and all that nonsense
                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     CompanyName = LEFT(CompanyName,
                                           PATINDEX('%;%', CompanyName) - 1)
                FROM    EDW_Staging.Genius.tmp_Company8
                WHERE   PATINDEX('%;%', CompanyName) > 0;

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     LegalName = LEFT(LegalName,
                                         PATINDEX('%;%', LegalName) - 1)
                FROM    EDW_Staging.Genius.tmp_Company8
                WHERE   PATINDEX('%;%', LegalName) > 0;

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     AddressName = LEFT(AddressName,
                                           PATINDEX('%;%', AddressName) - 1)
                FROM    EDW_Staging.Genius.tmp_Company8
                WHERE   PATINDEX('%;%', AddressName) > 0;

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Address = REPLACE(Address, ';', ' ');

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     AddressLine1 = REPLACE(AddressLine1, ';', ' ');

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     AddressLine2 = REPLACE(AddressLine2, ';', ' ');

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     AddressLine3 = REPLACE(AddressLine3, ';', ' ');


				-- **** Broker EDT details ***
                SELECT LTRIM(RTRIM(N8NACD)) AS N8NACD ,
                      LTRIM(RTRIM(N8AT04)) AS N8AT04 ,
                      LTRIM(RTRIM(N8AT05)) AS N8AT05
                INTO ##BrokerEDTdetails
                FROM   SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails
                WHERE  ( ( CONVERT(VARCHAR(10), N8AT01)
                          + CONVERT(VARCHAR(10), N8NACD) ) IN (
                        SELECT    CONVERT(VARCHAR(10), MAX(N8AT01))
                                  + CONVERT(VARCHAR(10), N8NACD)
                        FROM      SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails COPY
-- added by TQ Aug-11-2015 restrict to assureds
                        WHERE     1 = 1
                                  AND N8NUCD = 'EDT'
                        GROUP BY  N8NACD ) )

                UPDATE  t8
                SET     t8.SL_License_No = EDTData.N8AT04 ,
                        t8.SLA_Number = EDTData.N8AT05
                FROM    EDW_Staging.Genius.tmp_Company8 t8
                        INNER JOIN ##BrokerEDTdetails EDTData ON EDTData.N8NACD = t8.CompanyCode;

                --##AAOBrokerdata
                SELECT LTRIM(RTRIM(N8NACD)) AS N8NACD ,
                      LTRIM(RTRIM(N8AT04)) AS N8AT04 ,
                      LTRIM(RTRIM(N8AT05)) AS N8AT05
                INTO ##AAOBrokerdata
                FROM   SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails
                WHERE  ( ( CONVERT(VARCHAR(10), N8AT01)
                          + CONVERT(VARCHAR(10), N8NACD) ) IN (
                        SELECT    CONVERT(VARCHAR(10), MAX(N8AT01))
                                  + CONVERT(VARCHAR(10), N8NACD)
                        FROM      SRC_GENIUS_DB.dbo.ZNN8DF00_AdditionalDetails COPY
                        WHERE     1 = 1
                                  AND N8NUCD = 'AAO'
                        GROUP BY  N8NACD ) )

                                  
                UPDATE  t8
                SET     t8.SL_License_No = aaoData.N8AT04 ,
                        t8.SLA_Number = aaoData.N8AT05
                FROM    EDW_Staging.Genius.tmp_Company8 t8
                        INNER JOIN ##AAOBrokerdata aaoData ON aaoData.N8NACD = t8.CompanyCode;


	-- ticker
	
				CREATE TABLE #MAP_COMPANY_Ticker(
					[CompanyCode] [varchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
					[Ticker] [varchar](200) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
				)

                INSERT  INTO #MAP_COMPANY_Ticker
                        SELECT  LTRIM(RTRIM(EUNACD)) CompanyCode ,
                                LTRIM(RTRIM(MYEDR1)) AS Ticker 
                        FROM    SRC_GENIUS_DB.dbo.ZNEUDF00 zneu
                                INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON EUEDSG = MYEDSG
                        WHERE   EUNUCD = 'ASD'
                                AND LTRIM(RTRIM(MYEDR1)) <> ''
                                AND LTRIM(RTRIM(MYEDR1)) <> '.';
	


                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Ticker = tc.Ticker
                FROM    EDW_Staging.Genius.tmp_Company8 co
                        INNER JOIN #MAP_COMPANY_Ticker tc ON tc.CompanyCode = co.CompanyCode;
	

	
	-- build CDC table
	-- policy and claim
	--USE SRC_GENIUS_DB;

        DECLARE @vdt_partition_date DATETIME
			  SELECT  @vdt_partition_date = current_partition_date
			  FROM    EDW_PREPROD.dbo.partition_manager
			  WHERE   table_name = 'ALL'
        --SELECT @vdt_partition_date

--        DROP TABLE #MAP_ZNNA_CDC

	-- main
	-- BASE TABLE CREATION
		CREATE TABLE #MAP_ZNNA_CDC(
			[companycode] [nvarchar](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
		)
                INSERT  INTO #MAP_ZNNA_CDC
                        SELECT DISTINCT
                                LTRIM(RTRIM(NANACD)) AS companycode
                        FROM    SRC_GENIUS_DB.dbo.GENZNNACHG
                        WHERE   COLLECTIONDATE >= @vdt_partition_date/*( SELECT  cdcdate
                                                    FROM    EDW_Staging.dbo.current_cdcdate
                                                  );*/
--adding historical records
UNION SELECT 'AIGE0006'  AS companycode UNION SELECT 'BIRC0013' UNION SELECT 'CAME0086' UNION SELECT 'CHIN0306' UNION SELECT 'FANH0002' UNION SELECT 'FANH0001' UNION SELECT 'GIBB0029' UNION SELECT 'GILE0036' UNION SELECT 'KMDA0001' UNION SELECT 'MBBO0001' UNION SELECT 'MEDI0302' UNION SELECT 'MUTU0049' UNION SELECT 
'PAND0011' UNION SELECT 'PEAC0046' UNION SELECT 'PIBR0001' UNION SELECT 'REIN0044' UNION SELECT 'SBIB0002' UNION SELECT 'SHAR0100' UNION SELECT 'SUTT0034' UNION SELECT 'WELL0254' UNION SELECT 'WEST0985'


	-- NOW ADD TRX LEVEL ITEMS

	-- 04 CLAIMANT
				CREATE TABLE #map_znna_cdc_tmp04(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
                INSERT  INTO #map_znna_cdc_tmp04
                        SELECT     DISTINCT
                                ZKFA.FAFACC AS CompanyCode
                        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
                        WHERE   ZKFA.FAFACC <> ''
                                AND LTRIM(RTRIM(ZKFA.FAFACC)) COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT DISTINCT
                                        CLMT_CODE
                                --FROM    EDW_PREPROD.dbo.ATT_CLAIMANT
                                FROM    EDW_PREPROD.cognos.ATT_CLAIMANT
                                WHERE   END_DATE = '12/31/9999' );

	-- 05 CLM ASSURED
				CREATE TABLE #map_znna_cdc_tmp05(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)

                INSERT  INTO #map_znna_cdc_tmp05
                        SELECT     DISTINCT
                                ZKFA.FAFAIN AS CompanyCode
                        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
                        WHERE   ZKFA.FAFAIN <> ''
                                AND LTRIM(RTRIM(ZKFA.FAFAIN)) COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT DISTINCT
                                        CA_CD
                                --FROM    EDW_PREPROD.dbo.ATT_CA
                                FROM    EDW_PREPROD.cognos.ATT_CA
                                WHERE   END_DATE = '12/31/9999' );

	-- 06 LOSS BROKER
				CREATE TABLE #map_znna_cdc_tmp06(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
                INSERT  INTO #map_znna_cdc_tmp06
                        SELECT     DISTINCT
                                ZKFA.FAFALB AS CompanyCode
                        FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
                        WHERE   ZKFA.FAFALB <> ''
                                AND LTRIM(RTRIM(ZKFA.FAFALB)) COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT DISTINCT
                                        LB_CD
                                --FROM    EDW_PREPROD.dbo.ATT_LB
                                FROM    EDW_PREPROD.cognos.ATT_LB
                                WHERE   END_DATE = '12/31/9999' );
	-- 07       
        SELECT DISTINCT
                src.NANACD AS CompanyCode
        INTO ##C8_CompanyCode
        FROM    SRC_GENIUS_DB.dbo.ZNNADF00_Name src
        LEFT JOIN EDW_Staging.Genius.tmp_Company8  tmp
        ON src.NANACD = tmp.CompanyCode
        WHERE tmp.CompanyCode IS NULL 

        CREATE TABLE #map_znna_cdc_tmp07(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
				INSERT  INTO #map_znna_cdc_tmp07
        SELECT CompanyCode FROM ##C8_CompanyCode


	-- 08
                CREATE TABLE #map_znna_cdc_tmp08(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
                INSERT  INTO #map_znna_cdc_tmp08
                        SELECT DISTINCT
                                ZUNI.NINACD AS companycode
                        FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement ZUNI
                        WHERE   NINIMS <> '2'
                                AND ZUNI.NINACD + '~' + ZUNI.NINUCD COLLATE SQL_Latin1_General_CP1_CI_AS NOT IN (
                                SELECT DISTINCT
                                        EDW_PREPROD.dbo.LOOKUP_NAME_INVOLVEMENTS.CompanyCode
                                        + '~'
                                        + EDW_PREPROD.dbo.LOOKUP_NAME_INVOLVEMENTS.NameInvolvementCode
                                FROM    EDW_PREPROD.dbo.LOOKUP_NAME_INVOLVEMENTS );

	--09 PAYEE
                CREATE TABLE #map_znna_cdc_tmp09(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
                INSERT  INTO #map_znna_cdc_tmp09
                        SELECT DISTINCT
                                EDW_Staging.dbo.IsNullOrBlank(ZKG0.G0G0PY,
                                                              '-9999') AS companycode
                        FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0
                        WHERE   ZKG0.G0FANO IN (
                                SELECT  FAFANO
                                FROM    EDW_Staging.Genius.MAP_Claims_CDC )
                                AND ZKG0.G0G0PY <> ''
                                AND LTRIM(RTRIM(ZKG0.G0G0PY)) COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT DISTINCT
                                        PAYEE_CD
                                --FROM    EDW_PREPROD.dbo.ATT_PAYEE
                                FROM    EDW_PREPROD.cognos.ATT_PAYEE
                                WHERE   END_DATE = '12/31/9999' );

	--10 ORIG BROKER
                CREATE TABLE #map_znna_cdc_tmp10(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
                INSERT  INTO #map_znna_cdc_tmp10
                        SELECT DISTINCT
                                ZSE0.E0E0N2 AS CompanyCode
                        FROM    SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader AS ZSE0
                        WHERE   ZSE0.E0E0N2 COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT DISTINCT
                                        ORIGN_BRKR_CD
                                --FROM    EDW_PREPROD.dbo.ATT_ORIGN_BRKR
                                FROM    EDW_PREPROD.cognos.ATT_ORIGN_BRKR
                                WHERE   END_DATE = '12/31/9999' );

	-- 13 TXN BROKER
                CREATE TABLE #map_znna_cdc_tmp13(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
                INSERT  INTO #map_znna_cdc_tmp13
                        SELECT DISTINCT
                                LTRIM(RTRIM(E5BRNC)) AS CompanyCode
                        FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5
                        WHERE   ZSE5.E5BRNC <> ''
                                AND LTRIM(RTRIM(ZSE5.E5BRNC)) COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT DISTINCT
                                        TRANSACTION_BROKER_CODE
                                --FROM    EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER
                                FROM    EDW_PREPROD.cognos.ATT_TRANSACTION_BROKER
                                WHERE   END_DATE = '12/31/9999' );

	-- 14 TXN ASSURED
                CREATE TABLE #map_znna_cdc_tmp14(
					[CompanyCode] [char](8) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL
				)
                INSERT  INTO #map_znna_cdc_tmp14
                        SELECT     
	DISTINCT                    LTRIM(RTRIM(E5N1CD)) AS CompanyCode
                        FROM    SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5
                        WHERE   ZSE5.E5N1CD <> ''
                                AND ZSE5.E5N1CD COLLATE DATABASE_DEFAULT NOT IN (
                                SELECT DISTINCT
                                        TRANSACTION_ASSURED_CODE
                                --FROM    EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED
                                FROM    EDW_PREPROD.cognos.ATT_TRANSACTION_ASSURED
                                WHERE   END_DATE = '12/31/9999' );

	-- add those trx records
                INSERT  INTO #MAP_ZNNA_CDC
                        ( companycode
                        )
                        SELECT DISTINCT
                                polclm.CompanyCode
                        FROM    ( SELECT DISTINCT
                                            c1.CompanyCode
                                  FROM      ( SELECT    CompanyCode
                                              FROM      #map_znna_cdc_tmp04
                                              UNION ALL
                                              SELECT    CompanyCode
                                              FROM      #map_znna_cdc_tmp05
                                              UNION ALL
                                              SELECT    CompanyCode
                                              FROM      #map_znna_cdc_tmp06
                                            ) c1
                                  UNION ALL
                                  SELECT DISTINCT
                                            n1.CompanyCode
                                  FROM      ( SELECT    CompanyCode
                                              FROM      #map_znna_cdc_tmp07
                                            ) n1
                                  UNION ALL
                                  SELECT    companycode
                                  FROM      #map_znna_cdc_tmp08
                                  UNION ALL
                                  SELECT    companycode
                                  FROM      #map_znna_cdc_tmp09
                                  UNION ALL
                                  SELECT DISTINCT
                                            EDW_Staging.dbo.IsNullOrBlank(tx.CompanyCode,
                                                              '-9999') AS CompanyCode
                                  FROM      #map_znna_cdc_tmp10 tx
                                  UNION ALL
                                  SELECT DISTINCT
                                            a1.CompanyCode
                                  FROM      (     
	-- 13
                                              SELECT    CompanyCode
                                              FROM      #map_znna_cdc_tmp13
                                              UNION ALL 
	-- 14
                                              SELECT    CompanyCode
                                              FROM      #map_znna_cdc_tmp14
                                            ) a1
                                  WHERE     CompanyCode <> ''
                                ) polclm
                        WHERE   polclm.CompanyCode NOT IN (
                                SELECT  companycode
                                FROM    #MAP_ZNNA_CDC );


                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     DomicileState = LTRIM(RTRIM(s.StateCode)) ,
                        DomicileStateName = LTRIM(RTRIM(s.StateName)) ,
                        Zone = LTRIM(RTRIM(z.BrokerZone))
                FROM    EDW_Staging.Genius.tmp_Company8 co
                        INNER JOIN EDW_Staging.dbo.map_broker_zone z ON co.AddressLine4 = z.DomicileState
                        INNER JOIN EDW_Staging.Genius.DomicileState s ON z.DomicileState = s.StateCode
                WHERE   BrokerFlag = 'Y'
                        AND co.Zone = 'Uncoded'
                        AND co.AddressLine4 <> 'Uncoded';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     DomicileState = LTRIM(RTRIM(s.StateCode)) ,
                        DomicileStateName = LTRIM(RTRIM(s.StateName)) ,
                        Zone = LTRIM(RTRIM(z.BrokerZone))
                FROM    EDW_Staging.Genius.tmp_Company8 co
                        INNER JOIN EDW_Staging.dbo.map_broker_zone z ON co.AddressLine4 = z.DomicileState
                        INNER JOIN EDW_Staging.Genius.DomicileState s ON z.DomicileState = s.StateCode
                WHERE   TransactionBrokerFlag = 'Y'
                        AND co.Zone = 'Uncoded'
                        AND co.AddressLine4 <> 'Uncoded';
	

	-- zone updates
                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Zone = 'NorthEast'
                WHERE   CompanyCode = 'BOSTON';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Zone = 'MidWest'
                WHERE   CompanyCode = 'CHICAGO';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Zone = 'NewYork'
                WHERE   CompanyCode = 'NEWYORK';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Zone = 'NewYork'
                WHERE   CompanyCode = 'TMPBRKHART';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Zone = 'OutsideUS'
                WHERE   CompanyCode = 'LONDON';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     Zone = 'NorthWest'
                WHERE   CompanyCode = 'SANFRAN';
	

	-- DJ Fix
                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     PostalCode = '11474-4463'
                WHERE   CompanyCode = 'kerw0003';
	

	-- awau fix
                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     CompanyName = 'Allied World Assurance US' ,
                        LegalName = 'Allied World Assurance US Inc.'
                WHERE   CompanyCode = 'awau';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     InsurerFlag = 'N' ,
                        TransactionInsurerFlag = 'N'
                WHERE   CompanyCode = 'ALLR0033';
	

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     TransactionAssuredFlag = 'Y'
                WHERE   TransactionAssuredFlag = 'N'
                        AND AssuredFlag = 'Y';
	
	-- company loader
	-- update zone based upon revised mappings at city level
                UPDATE  tc
                SET     Zone = bzc.ProductionRegion
                FROM    EDW_Staging.Genius.tmp_Company8 tc
                        INNER JOIN EDW_Staging.dbo.map_broker_zone_city bzc ON bzc.BrokerState = tc.DomicileStateName
                                                              AND bzc.BrokerAddressLine3 = tc.AddressLine3;

	
	-- final zone updates
	-- update descriptions on state names
                UPDATE  ccc
                SET     DomicileStateName = sss.Description
                FROM    EDW_Staging.Genius.tmp_Company8 ccc
                        INNER JOIN DM_DataStandard.dbo.State sss ON sss.CodeValue = ccc.DomicileState
                WHERE   ccc.DomicileStateName = 'Uncoded'
                        AND ccc.DomicileState <> 'Uncoded';

-- update zones for city specific data
                UPDATE  ccc
                SET     Zone = bzc.ProductionRegion
                FROM    EDW_Staging.Genius.tmp_Company8 ccc
                        INNER JOIN EDW_Staging.dbo.map_broker_zone_city bzc ON UPPER(bzc.BrokerState) = ccc.DomicileStateName
                                                              AND bzc.BrokerAddressLine3 = ccc.AddressLine3
                WHERE   ccc.BrokerFlag = 'y'
                        OR ccc.TransactionBrokerFlag = 'y';
	-- company name fixes
                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     CompanyName = 'Allied World Surplus Lines Insurance Company' ,
                        LegalName = 'Allied World Surplus Lines Insurance Company'
                WHERE   CompanyCode = 'DSI';

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     CompanyName = 'Allied World Specialty Insurance Company' ,
                        LegalName = 'Allied World Specialty Insurance Company'
                WHERE   CompanyCode = 'DNA';

                UPDATE  EDW_Staging.Genius.tmp_Company8
                SET     CompanyName = 'Allied World Insurance Company' ,
                        LegalName = 'Allied World Insurance Company'
                WHERE   CompanyCode = 'AWRE';


                TRUNCATE TABLE EDW_Staging.Genius.Company;
	

                          SELECT  tmp_Company8.CompanyCode ,
                                CompanyName ,
                                LegalName ,
                                AddressName ,
                                DomicileRegion ,
                                DomicileCountry ,
                                DomicileState ,
                                Address ,
                                PostalCode ,
                                Fortune500 ,
                                NAIC ,
                                MarketCapital ,
                                AnnualRevenue ,
                                DunnandBradstreetNumber ,
                                PhoneNumber ,
                                FaxNumber ,
                                EMailAddress ,
                                BrokerFlag ,
                                InsurerFlag ,
                                AssuredFlag ,
                                RSCBrokerFlag ,
                                OriginalBrokerFlag ,
                                CaptiveFlag ,
                                ReassuredFlag ,
                                SICCode ,
                                ParticipantFlag ,
                                DomicileRegionName ,
                                DomicileCountryName ,
                                DomicileStateName ,
                                AddressLine1 ,
                                AddressLine2 ,
                                AddressLine3 ,
                                AddressLine4 ,
                                AddressLine5 ,
                                ClaimantFlag ,
                                CLM_AssuredFlag ,
                                CLM_LossBrokerFlag ,
                                PayeeFlag ,
                                SettlementFlag ,
                                TransactionBrokerFlag ,
                                TransactionInsurerFlag ,
                                TransactionAssuredFlag ,
                                SL_License_No ,
                                SLA_Number ,
                                TotRevenue ,
                                ULCarrierFlag ,
                                Zone
                        INTO ##tmp_Company8_MAP_ZNNA_CDC
                        FROM    EDW_Staging.Genius.tmp_Company8 tmp_Company8
                                INNER JOIN #MAP_ZNNA_CDC MAP_ZNNA_CDC ON tmp_Company8.CompanyCode = MAP_ZNNA_CDC.companycode; 


                INSERT  INTO EDW_Staging.Genius.Company
                        ( CompanyCode ,
                          CompanyName ,
                          LegalName ,
                          AddressName ,
                          DomicileRegion ,
                          DomicileCountry ,
                          DomicileState ,
                          Address ,
                          PostalCode ,
                          Fortune500 ,
                          NAIC ,
                          MarketCapital ,
                          AnnualRevenue ,
                          DunnandBradstreetNumber ,
                          PhoneNumber ,
                          FaxNumber ,
                          EMailAddress ,
                          BrokerFlag ,
                          InsurerFlag ,
                          AssuredFlag ,
                          RSCBrokerFlag ,
                          OriginalBrokerFlag ,
                          CaptiveFlag ,
                          ReassuredFlag ,
                          SICCode ,
                          ParticipantFlag ,
                          DomicileRegionName ,
                          DomicileCountryName ,
                          DomicileStateName ,
                          AddressLine1 ,
                          AddressLine2 ,
                          AddressLine3 ,
                          AddressLine4 ,
                          AddressLine5 ,
                          ClaimantFlag ,
                          CLM_AssuredFlag ,
                          CLM_LossBrokerFlag ,
                          PayeeFlag ,
                          SettlementFlag ,
                          TransactionBrokerFlag ,
                          TransactionInsurerFlag ,
                          TransactionAssuredFlag ,
                          SL_Licence_No ,
                          SLA_Number ,
                          TotRevenue ,
                          ULCarrierFlag ,
                          Zone
                        )
                        SELECT  CompanyCode ,
                                CompanyName ,
                                LegalName ,
                                AddressName ,
                                DomicileRegion ,
                                DomicileCountry ,
                                DomicileState ,
                                Address ,
                                PostalCode ,
                                Fortune500 ,
                                NAIC ,
                                MarketCapital ,
                                AnnualRevenue ,
                                DunnandBradstreetNumber ,
                                PhoneNumber ,
                                FaxNumber ,
                                EMailAddress ,
                                BrokerFlag ,
                                InsurerFlag ,
                                AssuredFlag ,
                                RSCBrokerFlag ,
                                OriginalBrokerFlag ,
                                CaptiveFlag ,
                                ReassuredFlag ,
                                SICCode ,
                                ParticipantFlag ,
                                DomicileRegionName ,
                                DomicileCountryName ,
                                DomicileStateName ,
                                AddressLine1 ,
                                AddressLine2 ,
                                AddressLine3 ,
                                AddressLine4 ,
                                AddressLine5 ,
                                ClaimantFlag ,
                                CLM_AssuredFlag ,
                                CLM_LossBrokerFlag ,
                                PayeeFlag ,
                                SettlementFlag ,
                                TransactionBrokerFlag ,
                                TransactionInsurerFlag ,
                                TransactionAssuredFlag ,
                                SL_License_No ,
                                SLA_Number ,
                                TotRevenue ,
                                ULCarrierFlag ,
                                Zone
                        FROM    ##tmp_Company8_MAP_ZNNA_CDC
                                


SELECT DISTINCT
                                tmpSTG.CompanyCode ,
                                CompanyName ,
                                LegalName ,
                                AddressName ,
                                DomicileRegion ,
                                DomicileCountry ,
                                DomicileState ,
                                Address ,
                                PostalCode ,
                                Fortune500 ,
                                NAIC ,
                                MarketCapital ,
                                AnnualRevenue ,
                                DunnandBradstreetNumber ,
                                PhoneNumber ,
                                FaxNumber ,
                                EMailAddress ,
                                BrokerFlag ,
                                InsurerFlag ,
                                AssuredFlag ,
                                RSCBrokerFlag ,
                                OriginalBrokerFlag ,
                                CaptiveFlag ,
                                ReassuredFlag ,
                                SICCode ,
                                ParticipantFlag ,
                                DomicileRegionName ,
                                DomicileCountryName ,
                                DomicileStateName ,
                                AddressLine1 ,
                                AddressLine2 ,
                                AddressLine3 ,
                                AddressLine4 ,
                                AddressLine5 ,
                                ClaimantFlag ,
                                CLM_AssuredFlag ,
                                CLM_LossBrokerFlag ,
                                PayeeFlag ,
                                SettlementFlag ,
                                TransactionBrokerFlag ,
                                TransactionInsurerFlag ,
                                TransactionAssuredFlag ,
                                SL_License_No ,
                                SLA_Number ,
                                TotRevenue ,
                                ULCarrierFlag ,
                                Zone
                        INTO ##tmpSTG
                        FROM    EDW_Staging.Genius.tmp_Company8 tmpSTG
                                --INNER JOIN EDW_PREPROD.dbo.ATT_ASSRD ATT ON tmpSTG.CompanyCode = ATT.ASSRD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                INNER JOIN EDW_PREPROD.cognos.ATT_ASSRD ATT ON tmpSTG.CompanyCode = ATT.ASSRD_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              AND ( tmpSTG.DunnandBradstreetNumber <> ATT.ASSRD_D_AND_B COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              OR tmpSTG.AddressLine1 <> ATT.ASSRD_ADDR_1 COLLATE SQL_Latin1_General_CP1_CI_AS
                                                              )
                        WHERE   ( ATT.END_DATE = CONVERT(DATETIME, '9999-12-31 00:00:00', 102) )
                                AND RIGHT(LTRIM(RTRIM(tmpSTG.DunnandBradstreetNumber)),
                                          4) NOT IN ( 'oded', '0000' )
                                AND tmpSTG.CompanyCode NOT IN (
                                SELECT  CompanyCode
                                FROM    EDW_Staging.Genius.Company );


                INSERT  INTO EDW_Staging.Genius.Company
                        ( CompanyCode ,
                          CompanyName ,
                          LegalName ,
                          AddressName ,
                          DomicileRegion ,
                          DomicileCountry ,
                          DomicileState ,
                          Address ,
                          PostalCode ,
                          Fortune500 ,
                          NAIC ,
                          MarketCapital ,
                          AnnualRevenue ,
                          DunnandBradstreetNumber ,
                          PhoneNumber ,
                          FaxNumber ,
                          EMailAddress ,
                          BrokerFlag ,
                          InsurerFlag ,
                          AssuredFlag ,
                          RSCBrokerFlag ,
                          OriginalBrokerFlag ,
                          CaptiveFlag ,
                          ReassuredFlag ,
                          SICCode ,
                          ParticipantFlag ,
                          DomicileRegionName ,
                          DomicileCountryName ,
                          DomicileStateName ,
                          AddressLine1 ,
                          AddressLine2 ,
                          AddressLine3 ,
                          AddressLine4 ,
                          AddressLine5 ,
                          ClaimantFlag ,
                          CLM_AssuredFlag ,
                          CLM_LossBrokerFlag ,
                          PayeeFlag ,
                          SettlementFlag ,
                          TransactionBrokerFlag ,
                          TransactionInsurerFlag ,
                          TransactionAssuredFlag ,
                          SL_Licence_No ,
                          SLA_Number ,
                          TotRevenue ,
                          ULCarrierFlag ,
                          Zone
                        )
                        SELECT DISTINCT
                                CompanyCode ,
                                CompanyName ,
                                LegalName ,
                                AddressName ,
                                DomicileRegion ,
                                DomicileCountry ,
                                DomicileState ,
                                Address ,
                                PostalCode ,
                                Fortune500 ,
                                NAIC ,
                                MarketCapital ,
                                AnnualRevenue ,
                                DunnandBradstreetNumber ,
                                PhoneNumber ,
                                FaxNumber ,
                                EMailAddress ,
                                BrokerFlag ,
                                InsurerFlag ,
                                AssuredFlag ,
                                RSCBrokerFlag ,
                                OriginalBrokerFlag ,
                                CaptiveFlag ,
                                ReassuredFlag ,
                                SICCode ,
                                ParticipantFlag ,
                                DomicileRegionName ,
                                DomicileCountryName ,
                                DomicileStateName ,
                                AddressLine1 ,
                                AddressLine2 ,
                                AddressLine3 ,
                                AddressLine4 ,
                                AddressLine5 ,
                                ClaimantFlag ,
                                CLM_AssuredFlag ,
                                CLM_LossBrokerFlag ,
                                PayeeFlag ,
                                SettlementFlag ,
                                TransactionBrokerFlag ,
                                TransactionInsurerFlag ,
                                TransactionAssuredFlag ,
                                SL_License_No ,
                                SLA_Number ,
                                TotRevenue ,
                                ULCarrierFlag ,
                                Zone
                        FROM    ##tmpSTG


	
                UPDATE  EDW_Staging.Genius.Company
                SET     Zone = 'Uncoded'
                WHERE   Zone = NULL; 

	-- dr broker type updates
                UPDATE  EDW_Staging.Genius.Company
                SET     DRBrokerType = ty.BrokerType
                FROM    EDW_Staging.Genius.Company co
                        INNER JOIN EDW_Staging.dbo.MAP_CRM_Broker_Types ty ON CompanyCode = Broker_Code;
	



	-- country name
                UPDATE  EDW_Staging.Genius.Company
                SET     DomicileCountryName = DOM_CTRY.CountryName
                FROM    EDW_Staging.Genius.Company CO
                        INNER JOIN EDW_Staging.Genius.DomicileCountry DOM_CTRY ON CO.DomicileCountry = DOM_CTRY.CountryCode;


                UPDATE  EDW_Staging.Genius.Company
                SET     Ticker = EDW_Staging.dbo.IsNullOrBlank(Ticker,
                                                              'Uncoded') ,
                        AMBestRating = EDW_Staging.dbo.IsNullOrBlank(AMBestRating,
                                                              'Uncoded') ,
                        ParentDBNumber = EDW_Staging.dbo.IsNullOrBlank(ParentDBNumber,
                                                              'Uncoded') ,
                        SL_Licence_No = EDW_Staging.dbo.IsNullOrBlank(SL_Licence_No,
                                                              'Uncoded') ,
                        SLA_Number = EDW_Staging.dbo.IsNullOrBlank(SLA_Number,
                                                              'Uncoded') ,
                        TotRevenue = EDW_Staging.dbo.IsNullOrBlank(TotRevenue,
                                                              'Uncoded') ,
                        SettlementFlag = EDW_Staging.dbo.IsNullOrBlank(SettlementFlag,
                                                              'N') ,
                        RPIIEffectiveFrom = EDW_Staging.dbo.IsNullOrBlank(RPIIEffectiveFrom,
                                                              '1/1/1900') ,
                        RPIIEffectiveTo = EDW_Staging.dbo.IsNullOrBlank(RPIIEffectiveTo,
                                                              '1/1/1900') ,
                        DRBrokerType = EDW_Staging.dbo.IsNullOrBlank(DRBrokerType,
                                                              'Uncoded') ,
                        DRBrokerDesignation = EDW_Staging.dbo.IsNullOrBlank(DRBrokerDesignation,
                                                              'Uncoded') ,
                        DRPartnerType = EDW_Staging.dbo.IsNullOrBlank(DRPartnerType,
                                                              'Uncoded') ,
                        DRNotForProfitFlag = EDW_Staging.dbo.IsNullOrBlank(DRNotForProfitFlag,
                                                              'Uncoded') ,
                        Zone = EDW_Staging.dbo.IsNullOrBlank(Zone, 'Uncoded') ,
                        AddressLine2 = ISNULL(AddressLine2, '');

                UPDATE  EDW_Staging.Genius.Company
                SET     InsurerFlag = 'N' ,
                        TransactionInsurerFlag = 'N'
                WHERE   CompanyCode = 'ALLR0033';

------------------------------------------------------------------------------------
--Updates from [usp_PostETLDataCleanup]
			-- tom quinn 07-28-2009 payee issue
			INSERT INTO edw_staging.Genius.COMPANY
								  (CompanyCode, CompanyName, LegalName, AddressName, DomicileRegion, DomicileCountry, DomicileState, [Address], PostalCode, Fortune500, NAIC, 
								  MarketCapital, AnnualRevenue, DunnandBradstreetNumber, PhoneNumber, FaxNumber, EMailAddress, BrokerFlag, InsurerFlag, AssuredFlag, RSCBrokerFlag, 
								  OriginalBrokerFlag, CaptiveFlag, ReassuredFlag, SICCode, ParticipantFlag, DomicileRegionName, DomicileCountryName, DomicileStateName, 
								  AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, ClaimantFlag, CLM_AssuredFlag, CLM_LossBrokerFlag, PayeeFlag, 
								  SettlementFlag, TransactionBrokerFlag, TransactionInsurerFlag, TransactionAssuredFlag, SL_Licence_No, SLA_Number, TotRevenue, ULCarrierFlag, Zone)

			SELECT     tmp_Company8.CompanyCode, CompanyName, LegalName, AddressName, DomicileRegion, DomicileCountry, DomicileState, [Address], PostalCode, Fortune500, NAIC, 
								  MarketCapital, AnnualRevenue, DunnandBradstreetNumber, PhoneNumber, FaxNumber, EMailAddress, BrokerFlag, InsurerFlag, AssuredFlag, RSCBrokerFlag, 
								  OriginalBrokerFlag, CaptiveFlag, ReassuredFlag, SICCode, ParticipantFlag, DomicileRegionName, DomicileCountryName, DomicileStateName, 
								  AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, ClaimantFlag, CLM_AssuredFlag, CLM_LossBrokerFlag, PayeeFlag, 
								  SettlementFlag, TransactionBrokerFlag, TransactionInsurerFlag, TransactionAssuredFlag, SL_License_No, SLA_Number, TotRevenue, ULCarrierFlag, Zone
			FROM         edw_staging.Genius.tmp_Company8 tmp_Company8 
			where companycode in (select distinct payeecode 
									from EDW_Staging.Genius.[TDS_Financials]
									where payeecode not in (select companycode 
															from edw_staging.Genius.COMPANY
															where payeeflag='y')
								 )

			UPDATE edw_staging.Genius.COMPANY
				SET Zone = 'Uncoded'
			where Zone = NULL 

			-- dr broker type updates
			update edw_staging.Genius.Company
				set DRBrokerType = ty.BrokerType
			from edw_staging.Genius.Company co
					inner join edw_staging.dbo.MAP_CRM_Broker_Types ty
						on companycode = broker_code

			-- country name
			UPDATE edw_staging.Genius.Company 
				SET DomicileCountryName = DOM_CTRY.CountryName 
			FROM         edw_staging.Genius.Company CO 
					INNER JOIN  edw_staging.Genius.DomicileCountry DOM_CTRY 
						ON CO.DomicileCountry = DOM_CTRY.CountryCode

			UPDATE edw_staging.Genius.Company 
			set Ticker			= edw_staging.dbo.IsNullOrBlank(Ticker, 'Uncoded')
				, AMBestRating	= edw_staging.dbo.IsNullOrBlank(AMBestRating, 'Uncoded')
				, ParentDBNumber	= edw_staging.dbo.IsNullOrBlank(ParentDBNumber, 'Uncoded')
				, SL_Licence_No	= edw_staging.dbo.IsNullOrBlank(SL_Licence_No, 'Uncoded')
				, SLA_Number		= edw_staging.dbo.IsNullOrBlank(SLA_Number, 'Uncoded') 
				, TotRevenue		= edw_staging.dbo.IsNullOrBlank(TotRevenue, 'Uncoded')
				, SettlementFlag	= edw_staging.dbo.IsNullOrBlank(SettlementFlag, 'N')
				, RPIIEffectiveFrom	= edw_staging.dbo.IsNullOrBlank(RPIIEffectiveFrom, '1/1/1900')
				, RPIIEffectiveTo		= edw_staging.dbo.IsNullOrBlank(RPIIEffectiveTo, '1/1/1900')
				, DRBrokerType		= edw_staging.dbo.IsNullOrBlank(DRBrokerType, 'Uncoded')
				, DRBrokerDesignation = edw_staging.dbo.IsNullOrBlank(DRBrokerDesignation, 'Uncoded')
				, DRPartnerType		= edw_staging.dbo.IsNullOrBlank(DRPartnerType, 'Uncoded')
				, DRNotForProfitFlag	= edw_staging.dbo.IsNullOrBlank(DRNotForProfitFlag, 'Uncoded')
				, Zone				= edw_staging.dbo.IsNullOrBlank(Zone, 'Uncoded')
				, AddressLine2		= isnull(AddressLine2,'')

			UPDATE c
			SET BrokerGeneral1 = N8AT04, BrokerGeneral2 = N8AT05
			FROM edw_staging.Genius.Company c
			JOIN ##BrokerEDTdetails b ON b.N8NACD = c.CompanyCode


--End updates from [usp_PostETLDataCleanup]
------------------------------------------------------------------------------------
DROP TABLE #tmp_Company6_CoArea;
DROP TABLE #tmp_Company7;
DROP TABLE #MAP_COMPANY_Ticker;
DROP TABLE #MAP_ZNNA_CDC;
DROP TABLE ##BrokerEDTdetails;
DROP TABLE ##AAOBrokerdata;
DROP TABLE #map_znna_cdc_tmp04;
DROP TABLE #map_znna_cdc_tmp05;
DROP TABLE #map_znna_cdc_tmp06;
DROP TABLE ##C8_CompanyCode;
DROP TABLE #map_znna_cdc_tmp07;
DROP TABLE #map_znna_cdc_tmp08;
DROP TABLE #map_znna_cdc_tmp09;
DROP TABLE #map_znna_cdc_tmp10;
DROP TABLE #map_znna_cdc_tmp13;
DROP TABLE #map_znna_cdc_tmp14;
DROP TABLE ##tmp_Company8_MAP_ZNNA_CDC;
DROP TABLE ##tmpSTG;
------------------------------------------------------------------------------------

--insert uncoded record (from usp_PostETLInsertUncoded_Policy)
insert into edw_staging.genius.Company
                      (CompanyCode, CompanyName, LegalName, AddressName, Address, AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, 
                      DomicileRegion, DomicileRegionName, DomicileCountry, DomicileCountryName, DomicileState, PostalCode, Fortune500, NAIC, MarketCapital, 
                      AnnualRevenue, DunnandBradstreetNumber, PhoneNumber, FaxNumber, SICCode, Ticker, AMBestRating, BrokerFlag, InsurerFlag, AssuredFlag, 
                      RSCBrokerFlag, OriginalBrokerFlag, CaptiveFlag, ReassuredFlag, ParticipantFlag, RPIIFlag, RPIIEffectiveFrom, RPIIEffectiveTo, ParentDBNumber, 
                      ClaimantFlag, CLM_AssuredFlag, CLM_LossBrokerFlag, DomicileStateName,PayeeFlag,SettlementFlag,TransactionBrokerFlag, TransactionInsurerFlag, TransactionAssuredFlag,ULCarrierFlag)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', '-9999', 'Uncoded', '-9999', 'Uncoded', 
                      '-9999', '-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', '-9999', 'Uncoded', 'Uncoded', 'Y', 'Y', 'Y', 'Y', 'Y', 'Y', 'Y', 
                      'Y', 'Y', 'Uncoded', 'Uncoded', 'Uncoded', 'Y', 'Y', 'Y', 'Uncoded','Y','Y','Y','Y','Y','Y')

		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].Genius.Company
	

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
	



