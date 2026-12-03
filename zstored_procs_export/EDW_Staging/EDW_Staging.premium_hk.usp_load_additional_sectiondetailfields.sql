-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_additional_sectiondetailfields


CREATE PROCEDURE premium_hk.usp_load_additional_sectiondetailfields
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
	
	        IF OBJECT_ID('tempdb.dbo.#sd_hk') IS NOT NULL
            DROP TABLE #sd_hk;

            SELECT    DISTINCT policy,
							   rencnt,
							   endcnt,
							   class,
							   STATTYPECODE,
							   STATVALCODE,
							   policyCodeType
			INTO #sd_hk			
			FROM(SELECT 
			           P.policy,
			           P.rencnt,
					   p.endcnt_latest AS endcnt ,
			           BUS_C.class,
			           BUS_C.styp20  AS STATTYPECODE ,
                       BUS_C.sval20 AS STATVALCODE,
					   RANK() OVER( PARTITION BY P.policy,P.rencnt,BUS_C.class ORDER BY BUS_C.endcnt DESC,lastmodified_date DESC,BUS_C.riskgp DESC, BUS_C.riskno DESC) AS rn, --PRG: Take the styp assiciated with max			   
					   P.policyCodeType 
            FROM      EDW_Staging.premium_hk.policy_postacquisition P
                      INNER JOIN AW_SRC.premium_hongkong.uwm120_delta AS BUS_C ON BUS_C.policy = P.policy
                                                              AND BUS_C.rencnt = P.rencnt
				WHERE BUS_C.archived = 0
				AND BUS_C.styp20 IS NOT NULL 
			)a WHERE rn = 1;
	
	   TRUNCATE TABLE EDW_Staging.premium_hk.additional_sectiondetail_fields;

        BEGIN TRANSACTION; 
			
 

		INSERT  INTO EDW_Staging.premium_hk.additional_sectiondetail_fields
				( POLICYCODE ,
				  SECTIONCODE ,
				  SECTIONDETAILCODE ,
				  TYPEOFCOMMODITY ,
				  PACKING ,
				  METHODOFTRANSIT ,
				  PORTOFLOADING ,
				  PORTOFDISCHARGE ,
				  INTERESTCATEGORY ,
				  DRVIODATAEXTRACT ,
				  ADDITIONALPERILS,
				  SPRINKLER ,
				  REMOTESITE ,
				  FLOORINDICATOR ,
				  TERRITORYLIMIT ,
				  HAZARDGROUP,
				  ECCLASSIFICATION ,
				  source_key
				)
				SELECT   DISTINCT p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                         p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ +ISNULL(CAST(T.class AS VARCHAR(5)), 0) AS SectionCode ,
                         p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'+ ISNULL(CAST(T.class AS VARCHAR(5)), 0)+ '_'+ ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
						CASE WHEN VW.STATTYPECODE = 'CC01' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC01' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC01' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC01' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC01' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC01' THEN VW5.STATVALUESHORTDESC
							 END AS TYPEOFCOMMODITY ,
						CASE WHEN VW.STATTYPECODE = 'CC02' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC02' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC02' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC02' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC02' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC02' THEN VW5.STATVALUESHORTDESC
							 END AS PACKING ,
						CASE WHEN VW.STATTYPECODE = 'CC03' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC03' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC03' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC03' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC03' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC03' THEN VW5.STATVALUESHORTDESC
							 END AS METHODOFTRANSIT ,
						CASE WHEN VW.STATTYPECODE = 'CC04' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC04' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC04' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC04' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC04' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC04' THEN VW5.STATVALUESHORTDESC
							 END AS PORTOFLOADING ,
						CASE WHEN VW.STATTYPECODE = 'CC05' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC05' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC05' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC05' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC05' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC05' THEN VW5.STATVALUESHORTDESC
							 END AS PORTOFDISCHARGE ,
						CASE WHEN VW.STATTYPECODE = 'CC06' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC06' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC06' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC06' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC06' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC06' THEN VW5.STATVALUESHORTDESC
							 END AS INTERESTCATEGORY ,
						CASE WHEN VW.STATTYPECODE = 'DRVO' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'DRVO' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'DRVO' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'DRVO' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'DRVO' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'DRVO' THEN VW5.STATVALUESHORTDESC
							 END AS DRVIODATAEXTRACT  ,
						CASE WHEN VW.STATTYPECODE = 'F001' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F001' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F001' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F001' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F001' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F001' THEN VW5.STATVALUESHORTDESC
							END AS ADDITIONALPERILS ,
						CASE WHEN VW.STATTYPECODE = 'F003' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F003' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F003' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F003' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F003' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F003' THEN VW5.STATVALUESHORTDESC
						END AS SPRINKLER ,
						CASE WHEN VW.STATTYPECODE = 'F004' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F004' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F004' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F004' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F004' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F004' THEN VW5.STATVALUESHORTDESC
						END AS REMOTESITE ,
						CASE WHEN VW.STATTYPECODE = 'F005' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F005' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F005' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F005' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F005' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F005' THEN VW5.STATVALUESHORTDESC
						END AS FLOORINDICATOR  ,
						CASE WHEN VW.STATTYPECODE = 'L001' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'L001' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'L001' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'L001' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'L001' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'L001' THEN VW5.STATVALUESHORTDESC
						END AS TERRITORYLIMIT ,
						CASE WHEN VW.STATTYPECODE = 'L002' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'L002' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'L002' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'L002' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'L002' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'L002' THEN VW5.STATVALUESHORTDESC
						END AS HAZARDGROUP ,
						CASE WHEN VW.STATTYPECODE = 'W001' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'W001' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'W001' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'W001' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'W001' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'W001' THEN VW5.STATVALUESHORTDESC
						END AS ECCLASSIFICATION ,
						@source_key
				FROM   AW_SRC.Premium_hongkong.uwm100_delta AS p							
					   INNER JOIN #sd_hk  T  ON T.policy = p.policy
                                                AND T.rencnt = p.rencnt
                                                AND T.endcnt = p.endcnt
                       CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,T.class,p.bs_cd,p.comdat) lob_sd
                       LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = T.class 
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW ON SUBSTRING(T.STATTYPECODE,
																	  1, 4) = VW.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  1, 4) = VW.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW1 ON SUBSTRING(T.STATTYPECODE,
																	  5, 4) = VW1.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  5, 4) = VW1.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW2 ON SUBSTRING(T.STATTYPECODE,
																	  9, 4) = VW2.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  9, 4) = VW2.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW3 ON SUBSTRING(T.STATTYPECODE,
																	  13, 4) = VW3.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  13, 4) = VW3.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW4 ON SUBSTRING(T.STATTYPECODE,
																	  17, 4) = VW4.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  17, 4) = VW4.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW5 ON SUBSTRING(T.STATTYPECODE,
																	  21, 4) = VW5.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  21, 4) = VW5.STATVALUECODE
				WHERE p.archived =0
				
				 UNION ALL				
				
						/* RI Section Detail Code for Facultative Policy */
						SELECT  DISTINCT
						            'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(RTRIM(T.class),'0') AS SectionCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + RTRIM(T.class) + '_' + ISNULL(lob.anlyc1,'0') AS SectionDetailCode ,
                            CASE WHEN VW.STATTYPECODE = 'CC01' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC01' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC01' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC01' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC01' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC01' THEN VW5.STATVALUESHORTDESC
							 END AS TYPEOFCOMMODITY ,
						CASE WHEN VW.STATTYPECODE = 'CC02' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC02' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC02' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC02' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC02' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC02' THEN VW5.STATVALUESHORTDESC
							 END AS PACKING ,
						CASE WHEN VW.STATTYPECODE = 'CC03' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC03' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC03' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC03' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC03' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC03' THEN VW5.STATVALUESHORTDESC
							 END AS METHODOFTRANSIT ,
						CASE WHEN VW.STATTYPECODE = 'CC04' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC04' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC04' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC04' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC04' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC04' THEN VW5.STATVALUESHORTDESC
							 END AS PORTOFLOADING ,
						CASE WHEN VW.STATTYPECODE = 'CC05' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC05' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC05' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC05' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC05' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC05' THEN VW5.STATVALUESHORTDESC
							 END AS PORTOFDISCHARGE ,
						CASE WHEN VW.STATTYPECODE = 'CC06' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'CC06' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'CC06' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'CC06' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'CC06' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'CC06' THEN VW5.STATVALUESHORTDESC
							 END AS INTERESTCATEGORY ,
						CASE WHEN VW.STATTYPECODE = 'DRVO' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'DRVO' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'DRVO' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'DRVO' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'DRVO' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'DRVO' THEN VW5.STATVALUESHORTDESC
							 END AS DRVIODATAEXTRACT  ,
						CASE WHEN VW.STATTYPECODE = 'F001' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F001' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F001' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F001' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F001' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F001' THEN VW5.STATVALUESHORTDESC
							END AS ADDITIONALPERILS ,
						CASE WHEN VW.STATTYPECODE = 'F003' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F003' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F003' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F003' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F003' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F003' THEN VW5.STATVALUESHORTDESC
						END AS SPRINKLER ,
						CASE WHEN VW.STATTYPECODE = 'F004' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F004' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F004' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F004' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F004' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F004' THEN VW5.STATVALUESHORTDESC
						END AS REMOTESITE ,
						CASE WHEN VW.STATTYPECODE = 'F005' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'F005' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'F005' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'F005' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'F005' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'F005' THEN VW5.STATVALUESHORTDESC
						END AS FLOORINDICATOR  ,
						CASE WHEN VW.STATTYPECODE = 'L001' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'L001' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'L001' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'L001' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'L001' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'L001' THEN VW5.STATVALUESHORTDESC
						END AS TERRITORYLIMIT ,
						CASE WHEN VW.STATTYPECODE = 'L002' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'L002' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'L002' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'L002' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'L002' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'L002' THEN VW5.STATVALUESHORTDESC
						END AS HAZARDGROUP ,
						CASE WHEN VW.STATTYPECODE = 'W001' THEN VW.STATVALUESHORTDESC
							 WHEN VW1.STATTYPECODE = 'W001' THEN VW1.STATVALUESHORTDESC
							 WHEN VW2.STATTYPECODE = 'W001' THEN VW2.STATVALUESHORTDESC
							 WHEN VW3.STATTYPECODE = 'W001' THEN VW3.STATVALUESHORTDESC
							 WHEN VW4.STATTYPECODE = 'W001' THEN VW4.STATVALUESHORTDESC
							 WHEN VW5.STATTYPECODE = 'W001' THEN VW5.STATVALUESHORTDESC
						END AS ECCLASSIFICATION ,
						@source_key
                       FROM   AW_SRC.Premium_hongkong.uwm100_delta AS p							
					   INNER JOIN #sd_hk  T  ON T.policy = p.policy
                                                AND T.rencnt = p.rencnt
                                                AND T.endcnt = p.endcnt
                       CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk(p.poltyp,T.class,p.bs_cd,p.comdat) lob_sd
                       LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = T.class 
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW ON SUBSTRING(T.STATTYPECODE,
																	  1, 4) = VW.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  1, 4) = VW.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW1 ON SUBSTRING(T.STATTYPECODE,
																	  5, 4) = VW1.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  5, 4) = VW1.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW2 ON SUBSTRING(T.STATTYPECODE,
																	  9, 4) = VW2.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  9, 4) = VW2.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW3 ON SUBSTRING(T.STATTYPECODE,
																	  13, 4) = VW3.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  13, 4) = VW3.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW4 ON SUBSTRING(T.STATTYPECODE,
																	  17, 4) = VW4.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  17, 4) = VW4.STATVALUECODE
						LEFT JOIN AW_SRC.premium_hongkong.VW_STATISTICS VW5 ON SUBSTRING(T.STATTYPECODE,
																	  21, 4) = VW5.STATTYPECODE
																	  AND SUBSTRING(T.STATVALCODE,
																	  21, 4) = VW5.STATVALUECODE
				WHERE p.archived =0
				AND T.PolicyCodeType = 'FNP'
				

				 UNION ALL

				/*  Section Detail Code for Treaty Policy */
                SELECT  DISTINCT
					               'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                                    'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode ,
									'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
									NULL AS TYPEOFCOMMODITY ,
									NULL AS PACKING ,
									NULL AS METHODOFTRANSIT ,
									NULL AS PORTOFLOADING ,
									NULL AS PORTOFDISCHARGE ,
									NULL AS INTERESTCATEGORY ,
									NULL AS DRVIODATAEXTRACT  ,
									NULL AS ADDITIONALPERILS ,
									NULL AS SPRINKLER ,
									NULL AS REMOTESITE ,
									NULL AS FLOORINDICATOR  ,
									NULL AS TERRITORYLIMIT ,
									NULL AS HAZARDGROUP ,
									NULL AS ECCLASSIFICATION ,
									@source_key
                FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
			 		LEFT JOIN AW_SRC.Premium_hongkong.uwm200_delta AS ri  ON tty.TreatyCode = ri.rico  AND ri.archived = 0
					LEFT JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp ON ri.policy = pp.policy  AND ri.rencnt = pp.rencnt AND pp.endcnt_latest = ri.endcnt
				WHERE tty.source_key = @source_key
									
				;

               				
        SET @vn_rows_processed = ROWCOUNT_BIG();

        
	
				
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

