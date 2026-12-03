-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_ADDITIONAL_DETAILS


--EXEC dbo.usp_load_LOOKUP_POLICY_ADDITIONAL_DETAILS

CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_ADDITIONAL_DETAILS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_ADDITIONAL_DETAILS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		02/09/2016	Kevin Broderick		Create lookup as requested by COT for reporting.
	**		06/30/2016	Kevin Broderick		Create HORIZON_REF as requested by COT for reporting.
	**		07/15/2016	Kevin Broderick		Create IsProfitCommissionDeferred  as requested by COT for reporting.
	**		07/22/2016	Kevin Broderick		Updated OB dateWritten join to be LEFT rather than INNER for polices w/o booking date
	**		12/13/2016	Robert Mc Gonigle Refined UPDATE of HORIZON_REFERENCE and PREMIUM_REFERENCE
	**                                  to eliminate NULLs.
	**		07/26/2019	Robert Mc Gonigle Added OPENBOX_REFERENCE. EDW-3449.
	**		04/07/2022	Sonal Pathak		SD-161429 Adding logic to pull Globex field from Genius
	**		08/03/2022  Robert Chamberlain  SD-194722 Adding logic to pull CRYPTORISK_INDICATOR from Dragon
	**		04/10/2023	Subodh Kulkarni		SD-232954 Adding logic to add Websure records with Lead/Follow Flag
	**		05/31/2023  Subodh Kulkarni     SD-240613 For Websure records- set Lead/Follow Flag to Leader/Follower(similar to OpenBox and Genius)
	**		07/01/2025	Vladyslav Kovalov	RPT-42	  Adding logic to pull UWS filed from Genius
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

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS

		;WITH lff AS (
			SELECT  DISTINCT
					mst.MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
					CASE WHEN MYCO01 = '1' THEN 'Leader'
						 WHEN MYCO01 = '2' THEN 'Follower'
						 ELSE ''
					END AS LEAD_FOLLOW_FLAG,
					CASE WHEN ext.MYCO02 = 'H' THEN 'High'
						 WHEN ext.MYCO02 = 'M' THEN 'Medium'
						 WHEN ext.MYCO02 = 'L' THEN 'Low'
						 ELSE ''
					END AS ConductRiskFlag,
					COALESCE(SFSFV4, 'N') AS IsRenewable

			FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master mst
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail Company ON mst.MAPNSN = Company.NCNACD
					INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section sec ON mst.MAMANU = sec.SKMANU
																	  AND mst.MAMASE = sec.SKMASE
					INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail secd ON sec.SKMANU = secd.SFMANU
																	  AND sec.SKMASE = secd.SFMASE
																	  AND sec.SKRKRS = secd.SFRKRS
					INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage cov ON secd.SFMANU = cov.COMANU
																	  AND secd.SFMASE = cov.COMASE
																	  AND secd.SFRKRS = cov.CORKRS
																	  AND secd.SFSDSQ = cov.COSDSQ
					INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU
																 AND cov.COMASE = ced.M0MASE
																 AND cov.CORKRS = ced.M0RKRS
																 AND cov.COSDSQ = ced.M0SDSQ
																 AND cov.COCVSQ = ced.M0CVSQ
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
			WHERE   cov.COCTCO = 'AFLD'
					AND MYEDDC = 'AFLDE1'
					AND ext.MYCO01 <> ''

		)

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS
			(PolicyNumber
			, POLICY_BOOKING_DATE
			, BOOKING_DATE_OID
			, POLICY_OID
			, LEAD_FOLLOW_FLAG
			, BROKER_SCHEME
			, ConductRiskFlag
			, IsRenewable)

		SELECT DISTINCT
				x.PolicyNumber ,
				x.POLICY_BOOKING_DATE ,
				x.BOOKING_DATE_OID ,
				CASE WHEN mpd.PLCY_NBR IS NOT NULL THEN mpd.BE_ID
					 WHEN mc.CONTRACT_REFERENCE IS NOT NULL THEN mc.BE_ID
				END AS POLICY_OID ,
				x.LEAD_FOLLOW_FLAG ,
				'',
				x.ConductRiskFlag,
				x.IsRenewable
		FROM    ( SELECT    LTRIM(RTRIM(m.MAPORF)) AS PolicyNumber ,
							CONVERT(DATETIME, RIGHT(( el.ELDTSE ), 6)) AS POLICY_BOOKING_DATE ,
							mt.BE_ID AS BOOKING_DATE_OID ,
							lff.LEAD_FOLLOW_FLAG ,
							lff.ConductRiskFlag ,
							lff.IsRenewable
				  FROM      SRC_GENIUS_DB.dbo.ZUELDF00_EndorsementLog el
							INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master m ON el.ELMANU = m.MAMANU
																	  AND el.ELMASE = m.MAMASE
							INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt ON CONVERT(DATETIME, RIGHT(( el.ELDTSE ),
																	  6)) = mt.K2PERIOD_OF_TIME
							LEFT JOIN lff ON LTRIM(RTRIM(m.MAPORF)) = LTRIM(RTRIM(lff.PolicyNumber))
				  WHERE     1 = 1
							AND LTRIM(RTRIM(el.ELEDNO)) = '000'
							AND el.ELDTSE <> 0
				  UNION
				  SELECT    sPolicyReference AS PolicyNumber ,
							dtDateWritten AS POLICY_BOOKING_DATE ,
							mt.BE_ID AS BOOKING_DATE_OID ,
							'' AS LEAD_FOLLOW_FLAG ,
							'' AS ConductRiskFlag ,
							'' AS IsRenewable
				  FROM      SRC_LLOYDS_DB.dbo.Policy
							LEFT JOIN EDW_PREPROD.dbo.MAP_TIME mt ON dtDateWritten = mt.K2PERIOD_OF_TIME
				) x
				LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.PLCY_NBR = x.PolicyNumber COLLATE DATABASE_DEFAULT
				LEFT JOIN EDW_PREPROD.dbo.MAP_CONTRACT mc ON mc.CONTRACT_REFERENCE = x.PolicyNumber COLLATE DATABASE_DEFAULT				
		WHERE   mpd.MSTR_PLCY_CD_1 = 'Not classified at this level';

--		08/03/2022  Robert Chamberlain  SD-194722 Adding logic to pull CRYPTORISK_INDICATOR from Dragon

		
		INSERT INTO EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS
					(PolicyNumber
					,POLICY_OID
					,CRYPTORISK_INDICATOR)
		
		SELECT DOBROAD.PLCY_NBR AS PolicyNumber
			  ,plcy.PLCY_CD AS POLICY_OID
			  ,DOBROAD.CRYPTORISK_INDICATOR
		FROM EDW_PREPROD.[dbo].[LOOKUP_DRAGON_POLICY_DOBROAD] DOBROAD
		LEFT JOIN edw_preprod.dbo.att_plcy_edw plcy
		ON DOBROAD.SUBID = plcy.DR_SUBMISSIONID
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_SUBMISSION Sub
		on DOBROAD.SUBID = Sub.SUBID
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS Details
		ON plcy.PLCY_CD = Details.POLICY_OID
		WHERE DOBROAD.CRYPTORISK_INDICATOR IS NOT NULL 
		AND Sub.SUBPRODUCT LIKE '%(Broad Form)%'
		AND Details.POLICY_OID IS NULL
		
		
		INSERT INTO EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS
					(PolicyNumber
					,POLICY_OID
					,CRYPTORISK_INDICATOR)
		
		SELECT DOPUB.PLCY_NBR AS PolicyNumber
			  ,plcy.PLCY_CD AS POLICY_OID
			  ,DOPUB.CRYPTORISK_INDICATOR
		FROM EDW_PREPROD.[dbo].[LOOKUP_DRAGON_POLICY_DOPUB] DOPUB
		LEFT JOIN EDW_PREPROD.dbo.att_plcy_edw plcy
		ON DOPUB.SUBID = plcy.DR_SUBMISSIONID
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_SUBMISSION Sub
		on DOPUB.SUBID = Sub.SUBID
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS Details
		ON plcy.PLCY_CD = Details.POLICY_OID
		WHERE DOPUB.CRYPTORISK_INDICATOR IS NOT NULL 
		AND Sub.SUBPRODUCT LIKE '%(Public Companies)%'
		AND Details.POLICY_OID IS NULL
		
		INSERT INTO EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS
					(PolicyNumber
					,POLICY_OID
					,CRYPTORISK_INDICATOR)
		
		SELECT DOPRIV.PLCY_NBR AS PolicyNumber
			  ,plcy.PLCY_CD AS POLICY_OID
			  ,DOPRIV.CRYPTORISK_INDICATOR
		FROM EDW_PREPROD.[dbo].[LOOKUP_DRAGON_POLICY_DOPRIV] DOPRIV
		LEFT JOIN edw_preprod.dbo.att_plcy_edw plcy
		ON DOPRIV.SUBID = plcy.DR_SUBMISSIONID
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_SUBMISSION Sub
		on DOPRIV.SUBID = Sub.SUBID
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS Details
		ON plcy.PLCY_CD = Details.POLICY_OID
		WHERE DOPRIV.CRYPTORISK_INDICATOR IS NOT NULL 
		AND Sub.SUBPRODUCT LIKE '%(Private Companies)%'
		AND Details.POLICY_OID IS NULL 


		IF OBJECT_ID('tempdb.dbo.#brkr', 'U') IS NOT NULL
		BEGIN
			DROP TABLE #brkr
		END

		SELECT  MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
					ZUNIDF00_NameInvolvement.NINACD Broker_Code,         
					SUBSTRING(NRNRNR,14,LEN(nrnrnr)-13) BrokerScheme
		INTO #brkr
			FROM    SRC_GENIUS_DB.dbo.ZUNIDF00_NameInvolvement
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine ON NINRGU = NRNRGU
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MAMANU = NIMANU
																	AND NIMASE = MAMASE
																	AND NINITP = '4'
					INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail ON NINACD = NCNACD
																	  AND NCNQSQ = '001'
					INNER JOIN EDW_PREPROD..MAP_POLICY_DIRECT mpd
						ON mpd.PLCY_NBR = MAPORF COLLATE DATABASE_DEFAULT
						AND mpd.BRKR_CD = ZUNIDF00_NameInvolvement.NINACD COLLATE DATABASE_DEFAULT
						AND mpd.MSTR_PLCY_1 = '$NOOID'

		UPDATE lpad
			SET lpad.BROKER_SCHEME = #brkr.BrokerScheme
		FROM EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS lpad
			INNER JOIN #brkr
				ON lpad.PolicyNumber = #brkr.PolicyNumber

		IF OBJECT_ID('tempdb.dbo.#globex', 'U') IS NOT NULL
		BEGIN
			DROP TABLE #globex
		END

		SELECT DISTINCT mst.MAPORF COLLATE Latin1_General_CI_AI as PolicyNumber, ext.MYCO07 as GlobexValue
		INTO #globex
		FROM src_genius_db.dbo.ZUMADF00_Master mst
		INNER JOIN src_genius_db.dbo.ZNNADF00_Name asrdNme
		ON mst.MAPNSN = asrdNme.NANACD
		INNER JOIN src_genius_db.dbo.ZNNADF00_Name brnchNme
		ON Mst.MAMABN = brnchNme.NANACD
		LEFT JOIN src_genius_db.dbo.ZNN8DF00_AdditionalDetails brnchAddDtl
		ON brnchNme.NANACD = brnchAddDtl.N8NACD AND brnchAddDtl.N8NUCD = 'BRH' 
			AND brnchAddDtl.N8AT01 = 
				(select max(AddDtl.N8AT01) from src_genius_db.dbo.ZNN8DF00_AdditionalDetails AddDtl 
				WHERE brnchAddDtl.N8NACD = AddDtl.N8NACD  AND brnchAddDtl.N8NUCD = AddDtl.N8NUCD)
		INNER JOIN src_genius_db.dbo.ZHC1DF00_Class1 deptNme
		ON Mst.MAMAC1 = deptNme.C1C1CD
		INNER JOIN src_genius_db.dbo.ZUSKDF00_Section sec 
		ON mst.MAMANU = sec.SKMANU AND mst.MAMASE = sec.SKMASE
		INNER JOIN src_genius_db.dbo.ZUSFDF00_SectionDetail secd
		ON sec.SKMANU = secd.SFMANU AND sec.SKMASE = secd.SFMASE AND sec.SKRKRS = secd.SFRKRS
		INNER JOIN src_genius_db.dbo.ZUCODF00_Coverage cov
		ON secd.SFMANU = cov.COMANU AND secd.SFMASE = cov.COMASE AND secd.SFRKRS = cov.CORKRS AND secd.SFSDSQ = cov.COSDSQ
		INNER JOIN src_genius_db.dbo.ZUM0DF00 ced ON cov.COMANU = ced.M0MANU AND cov.COMASE = ced.M0MASE AND cov.CORKRS = ced.M0RKRS AND cov.COSDSQ = ced.M0SDSQ AND cov.COCVSQ = ced.M0CVSQ
		INNER JOIN src_genius_db.dbo.ZUMYDF00 ext ON ced.M0EDSG = ext.MYEDSG
		LEFT JOIN src_genius_db.dbo.ZNNRDF00_NarrativeLine narr on ext.MYNRGU = narr.NRNRGU
		WHERE cov.COCTCO = 'WRLD' AND ext.MYCO07 in ('G','R','O') -- ext.MYCO07 = GLOBEX Indicator

		UPDATE lpad
			SET lpad.IsGlobex = #globex.GlobexValue
		FROM EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS lpad
			INNER JOIN #globex
				ON lpad.PolicyNumber = #globex.PolicyNumber

		/* HORIZON REFERENCE START*/

		IF OBJECT_ID('tempdb.dbo.#hrizn', 'U') IS NOT NULL
		BEGIN
			DROP TABLE #hrizn
		END

		SELECT   mst.MAPORF AS Master_Reference ,
                        --MAX(LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))) AS Additional_Field_Value
CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9, 4))) = '0022'
 THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))
 WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13, 4))) = '0022'
 THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 18, 61)))
END AS Horizon_ref,
REPLACE((LTRIM(RTRIM(CAST((CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9, 4))) = '0010'
 THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))
 WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13, 4))) = '0010'
 THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 18, 61)))
END) AS varchar(17) )))), '/', '') AS PREMIUM_Policy_ref--need to check for /    

, CASE WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 9, 4))) = '0088'
 THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 14, 61)))
 WHEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 13, 4))) = '0088'
 THEN LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR, 18, 61)))
END AS OpenBox_ref

				INTO #hrizn
               FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master AS mst
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNCDF00_CompanyDetail AS Company ON mst.MAPNSN = Company.NCNACD
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section AS sec ON mst.MAMANU = sec.SKMANU
                                                              AND mst.MAMASE = sec.SKMASE
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail AS secd ON sec.SKMANU = secd.SFMANU
                                                              AND sec.SKMASE = secd.SFMASE
                                                              AND sec.SKRKRS = secd.SFRKRS
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage AS cov ON secd.SFMANU = cov.COMANU
                                                              AND secd.SFMASE = cov.COMASE
                                                              AND secd.SFRKRS = cov.CORKRS
                                                              AND secd.SFSDSQ = cov.COSDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 AS ced ON cov.COMANU = ced.M0MANU
                                                              AND cov.COMASE = ced.M0MASE
                                                              AND cov.CORKRS = ced.M0RKRS
                                                              AND cov.COSDSQ = ced.M0SDSQ
                                                              AND cov.COCVSQ = ced.M0CVSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 AS ext ON ced.M0EDSG = ext.MYEDSG
                        INNER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine AS nrr ON cov.COCVNG = nrr.NRNRGU
               WHERE    1 = 1
                        AND cov.COCTCO = 'AFLD'
                        AND (LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                9, 4))) IN ('0010', '0022', '0088') OR (
                                  LTRIM(RTRIM(SUBSTRING(nrr.NRNRNR,
                                  13, 4)))  IN ('0010', '0022', '0088')))
             
		IF OBJECT_ID('tempdb.dbo.#hrizn2', 'U') IS NOT NULL
		BEGIN
			DROP TABLE #hrizn2
		END
		
		--eliminate nulls where the policy has a horizon or premium reference
		SELECT Master_Reference, MAX(Horizon_ref) AS Horizon_ref, MAX(PREMIUM_Policy_ref) AS PREMIUM_Policy_ref,  MAX(OpenBox_ref) AS OpenBox_ref
		INTO #hrizn2
    FROM #hrizn
    GROUP BY Master_Reference


		UPDATE lpad	
			SET HORIZON_REFERENCE = SUBSTRING(#hrizn2.Horizon_ref,1,30), PREMIUM_REFERENCE = SUBSTRING(#hrizn2.PREMIUM_Policy_ref,1,30), OPENBOX_REFERENCE = SUBSTRING(#hrizn2.OpenBox_ref,1,30)
		FROM    EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS lpad
				LEFT JOIN #hrizn2 ON lpad.PolicyNumber = #hrizn2.Master_Reference COLLATE DATABASE_DEFAULT;

		-- UWS Load Start
		update lpad set
			lpad.UWSCD = s.NameCode,
			lpad.UWSNAME = s.Name
		from [EDW_PREPROD].[dbo].[LOOKUP_POLICY_ADDITIONAL_DETAILS] lpad
			join (	select
						m.MAPORF as PolicyNumber,
						ni.NINACD as NameCode,
						n.NANANM as Name
					from [SRC_GENIUS_DB].[dbo].[ZUNIDF00_NameInvolvement] ni
						join [SRC_GENIUS_DB].[dbo].ZUMADF00_Master m on (ni.NIMANU=m.MAMANU) and (ni.NIMASE=m.MAMASE)
						join [SRC_GENIUS_DB].[dbo].ZNNADF00_Name n on ni.NINACD=n.NANACD						
					where ni.NINUCD = 'UWS') s 
						on lpad.PolicyNumber = s.PolicyNumber COLLATE Latin1_General_CI_AI
		-- UWS Load End
		-- Set IsProfitCommissionDeferred Flag
		UPDATE lpad
			SET lpad.IsProfitCommissionDeferred = 'Yes'
		FROM EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS lpad
		--SELECT  p.sPolicyReference collate SQL_Latin1_General_CP1_CI_AS AS PolicyNumber ,
		--		'Yes' AS IsProfitCommissionDeferred
		INNER JOIN src_lloyds_db.dbo.Policy P
			ON lpad.PolicyNumber = p.sPolicyReference COLLATE DATABASE_DEFAULT
		INNER JOIN src_lloyds_db.dbo.Policysection ps
				ON P.lPolicyKey = PS.lPolicyKey
		INNER JOIN src_lloyds_db.dbo.policydeduction pd
				ON ps.lPolicySectionKey = pd.lPolicySectionKey
		INNER JOIN src_lloyds_db.dbo.TypeOfDeduction tod
				ON pd.lTypeOfDeductionKey = tod.lTypeOfDeductionKey
				   AND tod.sDeduction IN ( 'Profit Commission Payable',
										   'Profit Commission (Estimate)' )
		LEFT JOIN src_lloyds_db.dbo.currency c
				ON pd.lFixedDeductionCcyKey = c.LCURRENCYKEY
		WHERE   P.lActivePolicyActivityKey = ps.lPolicyActivityKey
				AND pd.bDeferred = -1


		/* HORIZON REFERENCE END*/
		
		/*update lead follow flag for OB*/
		update 
		ad
		set lead_follow_flag=
		case ape.LLOYDS_LEADER1_CD
		when 'L2232' then 'Leader'
		else 'Follower'
		end 
		from 
		edw_preprod.dbo.lookup_policy_additional_details ad inner join
		EDW_PREPROD.dbo.ATT_PLCY_EDW ape on ad.policynumber=ape.plcy_nbr
		where
		ape.POLICY_SOURCE='OPENBOX'
		
		/*Code Begin --SD-232954 Add Websure records with Lead/Follow Flag*/
		
		 INSERT INTO EDW_PREPROD.dbo.LOOKUP_POLICY_ADDITIONAL_DETAILS
			(PolicyNumber
			,POLICY_BOOKING_DATE
			,BOOKING_DATE_OID
			,LEAD_FOLLOW_FLAG)

			SELECT LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber, 1, 15), ''), '-9999'))) + '/'
				   + CAST(wpolicy.PolicyCode AS VARCHAR(10)) AS PolicyNumber
				   ,CAST(wpolicy.CertDate AS DATE) AS POLICY_BOOKING_DATE
				   ,mt.BE_ID AS BOOKING_DATE_OID
				   --SD-240613 sukulkarni: Set Websure Lead/Follow flags to be consistent with Openbox and Genius
				   ,CASE wpolicy.ExtraInfo2 WHEN 'Lead' THEN 'Leader' WHEN 'Follow' THEN 'Follower' ELSE wpolicy.ExtraInfo2 END AS LEAD_FOLLOW_FLAG 
			FROM AW_STG.[websure].[qryEDW_Policy] wpolicy
				LEFT JOIN EDW_PREPROD.dbo.MAP_TIME mt
				ON CONVERT(DATETIME, LEFT((wpolicy.CertDate), 12)) = mt.K2PERIOD_OF_TIME;

		/*Code End --SD-232954 Add Websure records with Lead/Follow Flag*/
		
		
		/*Gather info for etl_controller*/
			  SELECT @vn_rows_processed = COUNT(*) FROM edw_preprod.dbo.lookup_policy_additional_details

        --SET @vn_rows_processed = ROWCOUNT_BIG()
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

