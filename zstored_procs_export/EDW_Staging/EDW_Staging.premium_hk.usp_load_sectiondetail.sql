-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_sectiondetail


CREATE PROCEDURE premium_hk.usp_load_sectiondetail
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



		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';

		-- Identify MIP Novation policies 
        IF OBJECT_ID('tempdb.dbo.#novation_data') IS NOT NULL  
           DROP TABLE #novation_data;  
		
		SELECT DISTINCT policy
		INTO #novation_data
		FROM EDW_PREPROD..LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE
		WHERE Novated_Policy_Flag = 'Novated'

		/**Multi Sicurr in Post Acq list		*/
		IF OBJECT_ID('tempdb.dbo.#multicurrency_policy')  IS NOT NULL
        DROP TABLE #multicurrency_policy;

		SELECT DISTINCT BUS_C.policy,BUS_C.rencnt,BUS_C.endcnt,BUS_C.class 
		INTO #multicurrency_policy
	    FROM AW_SRC.premium_hongkong.uwm120_delta AS BUS_C
	    WHERE EXISTS (   SELECT 1
						FROM AW_SRC.premium_hongkong.uwm120_delta AS BUS_C2
					   WHERE BUS_C.policy   = BUS_C2.policy
						 AND BUS_C.rencnt   = BUS_C2.rencnt
						 AND BUS_C.endcnt   = BUS_C2.endcnt
						 AND BUS_C.class    = BUS_C2.class
						 AND BUS_C.sicurr   <> BUS_C2.sicurr
						 AND BUS_C.archived = BUS_C2.archived)
	    AND BUS_C.archived = 0
	    AND EXISTS (   SELECT 1
						FROM EDW_Staging.premium_hk.policy_postacquisition AS pp
					   WHERE pp.policy        = BUS_C.policy
						 AND pp.rencnt        = BUS_C.rencnt
						 AND pp.endcnt_latest = BUS_C.endcnt);

       CREATE  INDEX tempmcp ON #multicurrency_policy (policy,rencnt,endcnt,class);



		IF OBJECT_ID('tempdb.dbo.#current_endorsement')  IS NOT NULL
        DROP TABLE #current_endorsement;

		SELECT a.*,ROW_NUMBER() OVER (PARTITION BY policy,rencnt,class ORDER BY endcnt DESC) AS rn
		INTO    #current_endorsement
		FROM
        (
          
        SELECT  p.policy ,
				p.rencnt ,
				p.endcnt AS endcnt ,
				bus_c.class, 
			   SUM(CASE WHEN risk.uom1_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom1_v
				              ELSE 0 END )AS Aggregate_Liability_Limit_1 ,
				SUM(CASE WHEN risk.uom1_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom1_v --'LG','LI','LP','PC','SF','YY','CY'
				         ELSE 0 END) AS Occurence_Limit_1,
				SUM(CASE WHEN risk.uom1_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom1_v ELSE 0 END) AS TIV_1,

				SUM(CASE WHEN risk.uom2_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom2_v 
				         ELSE 0 END) AS Aggregate_Liability_Limit_2 ,
				SUM(CASE WHEN risk.uom2_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom2_v 
						 ELSE 0 END) AS Occurence_Limit_2,
				SUM(CASE WHEN risk.uom2_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom2_v ELSE 0 END) AS TIV_2,

				SUM(CASE WHEN risk.uom3_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom3_v 
						 ELSE 0 END) AS Aggregate_Liability_Limit_3 ,
				SUM(CASE WHEN risk.uom3_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom3_v 
						 ELSE 0 END) AS Occurence_Limit_3,
				SUM(CASE WHEN risk.uom3_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom3_v ELSE 0 END) AS TIV_3,

				SUM(CASE WHEN risk.uom4_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom4_v 
				         ELSE 0 END) AS Aggregate_Liability_Limit_4 ,
				SUM(CASE WHEN risk.uom4_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom4_v 
				         ELSE 0 END) AS Occurence_Limit_4,
				SUM(CASE WHEN risk.uom4_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom4_v ELSE 0 END) AS TIV_4,--'SI','TA','TI','ES'
				SUM(bus_c.sigr) AS SumInsured,
				MAX(bus_c.sicurr) AS sicurr,
				MAX(bus_c.siexch) AS siexch,
				pp.policyCodeType--,
				--ROW_NUMBER() OVER (PARTITION BY p.policy,p.rencnt,bus_c.class ORDER BY p.endcnt DESC) AS rn
		--INTO    #current_endorsement
        FROM    AW_SRC.premium_hongkong.uwm100_delta AS p
		        INNER JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp 
				                               ON pp.policy = p.policy 
											   AND pp.rencnt =  p.rencnt
                INNER JOIN AW_SRC.premium_hongkong.uwm120_delta AS bus_c ON 
                                                bus_c.policy = p.policy
                                                AND bus_c.rencnt = p.rencnt
												AND bus_c.endcnt = p.endcnt
                LEFT JOIN AW_SRC.premium_hongkong.uwm130_delta AS risk ON p.policy = risk.policy
                                              AND bus_c.endcnt = risk.endcnt
                                              AND p.rencnt = risk.rencnt
                                              AND bus_c.riskgp = risk.riskgp
                                              AND bus_c.riskno = risk.riskno
											  and risk.archived = 0
											  AND risk.policy != ''
            WHERE    ISNULL(bus_c.policy, '') != ''
					and bus_c.archived = 0
					AND p.archived = 0
					AND NOT EXISTS (SELECT 1 FROM #multicurrency_policy m WHERE p.policy = m.policy AND p.rencnt = m.rencnt AND p.endcnt = m.endcnt AND m.class = bus_c.class)
		GROUP BY  p.policy,
		 		p.rencnt ,
				p.endcnt ,
				bus_c.class,pp.policyCodeType 

	  UNION ALL
      
	   SELECT   p.policy ,
				p.rencnt ,
				p.endcnt AS endcnt ,
				bus_c.class, 
			    SUM(CASE WHEN risk.uom1_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom1_v*bus_c.siexch
				              ELSE 0 END )AS Aggregate_Liability_Limit_1 ,
				SUM(CASE WHEN risk.uom1_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom1_v*bus_c.siexch 
				         ELSE 0 END) AS Occurence_Limit_1,
				SUM(CASE WHEN risk.uom1_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom1_v*bus_c.siexch ELSE 0 END) AS TIV_1,

				SUM(CASE WHEN risk.uom2_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom2_v*bus_c.siexch 
				         ELSE 0 END) AS Aggregate_Liability_Limit_2 ,
				SUM(CASE WHEN risk.uom2_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom2_v*bus_c.siexch 
						 ELSE 0 END) AS Occurence_Limit_2,
				SUM(CASE WHEN risk.uom2_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom2_v*bus_c.siexch ELSE 0 END) AS TIV_2,

				SUM(CASE WHEN risk.uom3_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom3_v*bus_c.siexch 
						 ELSE 0 END) AS Aggregate_Liability_Limit_3 ,
				SUM(CASE WHEN risk.uom3_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom3_v*bus_c.siexch 
						 ELSE 0 END) AS Occurence_Limit_3,
				SUM(CASE WHEN risk.uom3_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom3_v*bus_c.siexch ELSE 0 END) AS TIV_3,

				SUM(CASE WHEN risk.uom4_c IN ('AD','AL','L3','L5','L7','LI','LL','LP','MB','ME') THEN risk.uom4_v*bus_c.siexch
				         ELSE 0 END) AS Aggregate_Liability_Limit_4 ,
				SUM(CASE WHEN risk.uom4_c IN ('AA','AE','AO','AP','CE','EA','L1','L2','L6','LD','LI','RL','WL') THEN risk.uom4_v*bus_c.siexch 
				         ELSE 0 END) AS Occurence_Limit_4,
				SUM(CASE WHEN risk.uom4_c IN ('AT','AW','BV','CB','EC','EE','IV','SA','SB','SC','SI','Z1','Z2','Z3','Z4') THEN risk.uom4_v*bus_c.siexch ELSE 0 END) AS TIV_4,
				SUM(bus_c.sigr*bus_c.siexch) AS SumInsured,
				'HKD' AS sicurr,
				1.00 AS siexch,
				pp.policyCodeType--,
				--ROW_NUMBER() OVER (PARTITION BY p.policy,p.rencnt,bus_c.class ORDER BY p.endcnt DESC) AS rn
        FROM    AW_SRC.premium_hongkong.uwm100_delta AS p
		        INNER JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp 
				                               ON pp.policy = p.policy 
											   AND pp.rencnt =  p.rencnt
                INNER JOIN AW_SRC.premium_hongkong.uwm120_delta AS bus_c ON 
                                                bus_c.policy = p.policy
                                                AND bus_c.rencnt = p.rencnt
												AND bus_c.endcnt = p.endcnt
                LEFT JOIN AW_SRC.premium_hongkong.uwm130_delta AS risk ON p.policy = risk.policy
                                              AND bus_c.endcnt = risk.endcnt
                                              AND p.rencnt = risk.rencnt
                                              AND bus_c.riskgp = risk.riskgp
                                              AND bus_c.riskno = risk.riskno
											  and risk.archived = 0
											  AND risk.policy != ''
            WHERE    1=1
					AND ISNULL(bus_c.policy, '') != ''
					and bus_c.archived = 0
					AND p.archived = 0
					--AND ISNULL(bus_c.siexch,0.0) <> 0.00
					AND  EXISTS (SELECT 1 FROM #multicurrency_policy m WHERE p.policy = m.policy AND p.rencnt = m.rencnt AND p.endcnt = m.endcnt AND bus_c.class = m.class)
		GROUP BY  p.policy,
		 		p.rencnt ,
				p.endcnt ,
				bus_c.class,pp.policyCodeType 
      )AS a;    
				
	CREATE CLUSTERED INDEX tempce ON #current_endorsement (policy,rencnt,endcnt,class);


        TRUNCATE TABLE EDW_Staging.premium_hk.sectiondetail 	;
        BEGIN TRANSACTION; 

		INSERT  INTO EDW_Staging.premium_hk.sectiondetail ( PolicyCode ,
          SectionCode ,
          SectionDetailCode ,
          SectionDetailName ,
          SectionDetailEndorsementNumber ,
          SectionDetailEndorsementStartDate ,
          SectionDetailEndorsementEndDate ,
          Kalido_TransactionDateTime ,
          TIV ,
          TIV_ExchangeRate ,
          Occurrence_Limit ,
          Occurrence_ExchangeRate ,
          Aggregate_Liability_Limit ,
          Aggregate_Liability_ExchangeRate ,
		  Total_AWAC_G_Lim,
		  OriginalCurrency,
          ProductCode ,
          LOBCode ,
          Industry_Class ,
          PUCCode,
		  PLCY_SD_RSK_LOC_CD,
		  PLCY_SD_AREA_2_CD,
		  PLCY_SD_AREA_3_CD,
		  source_key
        )
        SELECT  DISTINCT b.PolicyCode ,
                b.SectionCode ,
                b.SectionDetailCode ,
                b.SectionDetailName ,
                b.SectionDetailEndorsementNumber ,
                b.SectionDetailEndorsementStartDate ,
                b.SectionDetailEndorsementEndDate ,
                b.Kalido_TransactionDateTime ,
                b.TIV ,
                b.TIV_ExchangeRate ,
                b.Occurrence_Limit,
                b.Occurrence_ExchangeRate ,
                b.Aggregate_Liability_Limit ,
                b.Aggregate_Liability_ExchangeRate ,
				b.Total_AWAC_G_Lim,
				b.OriginalCurrency  ,
                b.ProductCode ,
                b.LOBCode ,
                b.Industry_Class ,
                b.PUCCode,
				b.PLCY_SD_RSK_LOC_CD,
				b.PLCY_SD_AREA_2_CD,
				b.PLCY_SD_AREA_3_CD,
				@source_key
        FROM    ( SELECT    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                            p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + UPPER(RTRIM(bus_c.class))AS SectionCode ,
                            p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + UPPER(RTRIM(bus_c.class)) + '_' + ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
							p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + UPPER(RTRIM(bus_c.class)) + '_' + ISNULL(lob.anlyc1,'0') AS SectionDetailName ,
                            p.endcnt AS SectionDetailEndorsementNumber ,
                            ISNULL(p.enddat,p.trndat) AS SectionDetailEndorsementStartDate ,
                            p.expdat AS SectionDetailEndorsementEndDate ,
                            p.trndat AS Kalido_TransactionDateTime ,
						    CAST(bus_c.TIV_1+bus_c.TIV_2+bus_c.TIV_3+bus_c.TIV_4  AS MONEY)AS TIV,
						    CASE WHEN bus_c.sicurr = 'USD'
                                         THEN 1.00
                                         ELSE bus_c.siexch*ex.ExchangeRate
                                    END  AS TIV_ExchangeRate ,
                            CAST(bus_c.Occurence_Limit_1 + bus_c.Occurence_Limit_2+ bus_c.Occurence_Limit_3+bus_c.Occurence_Limit_4 AS MONEY) AS Occurrence_Limit,
						    CASE WHEN bus_c.sicurr = 'USD'
                                         THEN 1.00
                                         ELSE bus_c.siexch*ex.ExchangeRate
                                    END  AS Occurrence_ExchangeRate ,
                            CAST(bus_c.Aggregate_Liability_Limit_1+ bus_c.Aggregate_Liability_Limit_2+ bus_c.Aggregate_Liability_Limit_3+bus_c.Aggregate_Liability_Limit_4 AS MONEY) AS Aggregate_Liability_Limit,
                            CASE WHEN bus_c.sicurr = 'USD'
                                         THEN 1.00
                                         ELSE bus_c.siexch*ex.ExchangeRate
                                    END  AS Aggregate_Liability_ExchangeRate ,
							CAST(bus_c.SumInsured AS MONEY) AS Total_AWAC_G_Lim,
				            bus_c.sicurr  AS OriginalCurrency  ,
							lob_sd.ProductDepartmentCode AS ProductCode ,
                            RTRIM(bus_c.class) + '_HK' AS LOBCode ,
                            lob.class AS Industry_Class ,
                            '-9999' AS PUCCode,
							'ASIA' AS PLCY_SD_RSK_LOC_CD,
							'HKONG' AS PLCY_SD_AREA_2_CD,
							'-9999' AS PLCY_SD_AREA_3_CD
                    FROM   AW_SRC.premium_hongkong.uwm100_delta AS p
                                    INNER JOIN 	#current_endorsement bus_c ON	bus_c.policy = p.policy
																			AND bus_c.rencnt = p.rencnt
																			AND bus_c.endcnt = p.endcnt
                                    CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,bus_c.class,p.bs_cd,p.comdat,p.trndat,p.acno1) lob_sd
                                    LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = bus_c.class /*AND lob.archived = 0*/
									LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON p.curbil = cur.PremiumCurrencyCode
																							AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  ExchangeRate,JoinMonth
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE   1=1
						  AND p.archived = 0
						  AND bus_c.rn = 1---latest endorsement 
						  AND p.policy NOT IN (SELECT policy COLLATE DATABASE_DEFAULT FROM #novation_data) -- Exclude policy endorsements, additions, etc for MIP novated policies (Project Gold)

			    UNION ALL				
				
						/* RI Section Detail Code for Facultative Policy */
						SELECT  DISTINCT
						            'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + UPPER(ISNULL(RTRIM(bus_c.class),'0')) AS SectionCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + UPPER(RTRIM(bus_c.class)) + '_' + ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + UPPER(RTRIM(bus_c.class)) + '_' + ISNULL(lob.anlyc1,'0') AS SectionDetailName ,
                                    p.endcnt AS SectionDetailEndorsementNumber ,
									ISNULL(p.enddat,p.trndat) AS SectionDetailEndorsementStartDate ,
									p.expdat AS SectionDetailEndorsementEndDate ,
									p.trndat AS Kalido_TransactionDateTime ,
									CAST(bus_c.TIV_1+bus_c.TIV_2+bus_c.TIV_3+bus_c.TIV_4  AS MONEY)AS TIV,
									CASE WHEN bus_c.sicurr = 'USD'
													THEN 1.00
													ELSE bus_c.siexch*ex.ExchangeRate
											END  AS TIV_ExchangeRate ,
									CAST(bus_c.Occurence_Limit_1 + bus_c.Occurence_Limit_2+ bus_c.Occurence_Limit_3+bus_c.Occurence_Limit_4 AS MONEY) AS Occurence_Limit,
									CASE WHEN bus_c.sicurr = 'USD'
													THEN 1.00
													ELSE bus_c.siexch*ex.ExchangeRate
											END  AS Occurrence_ExchangeRate ,
									CAST(bus_c.Aggregate_Liability_Limit_1+ bus_c.Aggregate_Liability_Limit_2+ bus_c.Aggregate_Liability_Limit_3+bus_c.Aggregate_Liability_Limit_4 AS MONEY) AS Aggregate_Liability_Limit,
									CASE WHEN bus_c.sicurr = 'USD'
													THEN 1.00
													ELSE bus_c.siexch*ex.ExchangeRate
											END  AS Aggregate_Liability_ExchangeRate ,
									CAST(bus_c.SumInsured AS MONEY) AS Total_AWAC_G_Lim,
									bus_c.sicurr  AS OriginalCurrency  ,
									lob_sd.ProductDepartmentCode AS ProductCode ,
									RTRIM(bus_c.class) + '_HK' AS LOBCode ,
									lob.class AS Industry_Class ,
									'-9999' AS PUCCode,
									'ASIA' AS PLCY_SD_RSK_LOC_CD,
									'HKONG' AS PLCY_SD_AREA_2_CD,
									'-9999' AS PLCY_SD_AREA_3_CD
                          FROM      AW_SRC.premium_hongkong.uwm100_delta AS p
                                    INNER JOIN 	#current_endorsement bus_c ON	bus_c.policy = p.policy
																			AND bus_c.rencnt = p.rencnt
																			AND bus_c.endcnt = p.endcnt
                                    CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,bus_c.class,p.bs_cd,p.comdat,p.trndat,p.acno1) lob_sd
                                    LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = bus_c.class /*AND lob.archived = 0*/
									LEFT JOIN DM_DataStandard.premium.CurrencyMap cur		ON p.curbil = cur.PremiumCurrencyCode
																							AND cur.Active = 1
									LEFT JOIN ETL.dbo.day d ON p.trndat = d.sql_date
                                    LEFT JOIN ( SELECT  ExchangeRate,JoinMonth
                                                FROM    EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                                                WHERE   CurrencyCode = 'HKD'
                                              ) ex ON d.accounting_period_code = ex.JoinMonth COLLATE DATABASE_DEFAULT
                          WHERE     p.archived = 0
									AND bus_c.PolicyCodeType = 'FNP'
									 AND bus_c.rn = 1---latest endorsement
				

				 UNION ALL

				/*  Section Detail Code for Treaty Policy */
                SELECT  DISTINCT
					               'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                                    'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode ,
									'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
									'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailName ,
                                    '001' AS SectionDetailEndorsementEndDate ,
									 tty.comdat AS SectionDetailEndorsementStartDate ,
									tty.terdat AS SectionDetailEndorsementEndDate ,
									tty.comdat AS Kalido_TransactionDateTime ,
									0.00 AS TIV,
									1.00  AS TIV_ExchangeRate ,
									0.00 AS Occurence_Limit,
									1.00 AS Occurrence_ExchangeRate ,
									0.00 AS Aggregate_Liability_Limit,
									1.00  AS Aggregate_Liability_ExchangeRate ,
									0.00 AS Total_AWAC_G_Lim,
									'-9999'  AS OriginalCurrency  ,
									'-9999' AS ProductCode ,
									'-9999' AS LOBCode ,
									'-9999' AS Industry_Class ,
									'-9999' AS PUCCode,
									'ASIA' AS PLCY_SD_RSK_LOC_CD,
									'HKONG' AS PLCY_SD_AREA_2_CD,
									'-9999' AS PLCY_SD_AREA_3_CD
                            FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
			 					LEFT JOIN AW_SRC.Premium_hongkong.uwm200_delta AS ri  ON tty.TreatyCode = ri.rico  AND ri.archived = 0
								LEFT JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp ON ri.policy = pp.policy  AND ri.rencnt = pp.rencnt AND pp.endcnt_latest = ri.endcnt
							WHERE tty.source_key = @source_key
									
                  ) AS b ;


			
		-- Update MIP novation and new business LOBs (Project Gold)
		UPDATE s
		SET s.LOBCode = 'MMI_ARCH_HK'
		FROM EDW_Staging.premium_hk.sectiondetail s
		JOIN #novation_data nov ON nov.policy COLLATE DATABASE_DEFAULT = CASE WHEN CHARINDEX('_', s.PolicyCode) > 0 THEN SUBSTRING(s.PolicyCode,0, CHARINDEX('_', s.PolicyCode)) ELSE s.PolicyCode END
				

				
        SET @vn_rows_processed = ROWCOUNT_BIG();

				
		/*risk location update*/

	/*	-- country
        UPDATE  sd
        SET     sd.PLCY_SD_AREA_2_CD = ISNULL(CountryOfOriginCode, '-9999') ,
                sd.PLCY_SD_AREA_3_CD = '-9999'
        FROM    EDW_Staging.premium_hk.sectiondetail AS sd
                LEFT JOIN EDW_Staging.premium_hk.policy p ON p.PolicyCode = sd.PolicyCode AND p.source_key = sd.source_key
		WHERE 	sd.source_key = @source_key;

		-- region update based on country
        UPDATE  sd
        SET     sd.PLCY_SD_RSK_LOC_CD = ISNULL(rl.RegionCode,'-9999')
        FROM    EDW_Staging.premium_hk.sectiondetail AS sd
                LEFT JOIN DM_DataStandard.dbo.RisklocationRegionmap rl ON rl.CountryCode = sd.PLCY_SD_AREA_2_CD COLLATE DATABASE_DEFAULT
		WHERE 	sd.source_key = @source_key; 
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
