-- Database: IBNR
-- Schema: admin
-- Procedure: spBuildMappingTable


CREATE 
PROCEDURE admin.spBuildMappingTable
AS 
	/*****************************************************************************
	**		Name:	admin.spBuildMappingTable
	**		Desc:	Checks for and adds any new values for IBNR mapping tables and creats keys
	**	 			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2015-03-02	Gray Eastaugh	Initial version
			2018-11-21	Gray Eastaugh	Update to force Tokio Re Participant to be renamed as per Jim Paulhus
	******************************************************************************/
BEGIN

-- Clear out tracking table for most recent merged values
TRUNCATE TABLE IBNR.map.LastMergedData



----------------------------------------------------
-- Ceded Policy 
----------------------------------------------------

	MERGE INTO 
		IBNR.map.CededPolicy AS CededPolTarget
	 USING (SELECT DISTINCT PLCY_NBR AS CededPolicyNumber FROM EDW_PREPROD.dbo.MAP_POLICY_RI WHERE ISNULL(PLCY_NBR,'Uncoded') NOT IN ('Not Classified at this level','Uncoded')) CededPolicySRC
		ON CededPolicySRC.CededPolicyNumber = CededPolTarget.CededPolicyNumber COLLATE database_default
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(CededPolicySRC.CededPolicyNumber)
		OUTPUT GETDATE(),'CededPolicy',Inserted.CededPolicyID, Inserted.CededPolicyNumber,NULL,NULL INTO IBNR.map.LastMergedData; 


----------------------------------------------------
-- Paricitpant
----------------------------------------------------

	SELECT DISTINCT 
		LTRIM(RTRIM(PART_CD)) COLLATE database_default AS ParticipantCode, 
		LTRIM(RTRIM(PART_LEGAL_NM)) COLLATE database_default AS ParticipantName,
		LTRIM(RTRIM(PART_CTRY)) COLLATE database_default AS ParticipantCountry
	INTO 
		#PartName
	FROM 
		EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW
	WHERE 
		END_DATE='9999-12-31'
		AND PART_CD NOT IN ( 'Not Classified at this level','TOKI0838')

	-- remove any participant code dupes (has sometimes been the case since Procede implementation)
	IF EXISTS (SELECT ParticipantCode, COUNT(0) AS RowCnt FROM #PartName GROUP BY ParticipantCode HAVING COUNT(0)>1)
	BEGIN
		-- remove dupes
		DECLARE @PartCode VARCHAR(25)=NULL
		DECLARE @RowCnt INT=0
		SELECT ParticipantCode, COUNT(0) AS RowCnt INTO #tmpFix FROM #PartName GROUP BY ParticipantCode HAVING COUNT(0)>1

		DECLARE rsDupeList CURSOR FOR SELECT ParticipantCode, RowCnt FROM #tmpFIx
		OPEN rsDupeList
		FETCH NEXT FROM rsDupeList INTO @PartCode,@RowCnt
		WHILE @@FETCH_STATUS=0
		BEGIN
			DELETE TOP (@RowCnt-1) FROM #PartName WHERE ParticipantCode=@PartCode
			FETCH NEXT FROM rsDupeList INTO @PartCode,@RowCnt
		END
		CLOSE rsDupeList
		DEALLOCATE rsDupeList
	END


	MERGE INTO  
		IBNR.map.Participant AS PartTarget
	 USING #PartName PartSRC
		ON PartSRC.ParticipantCode = PartTarget.ParticipantCode
	 WHEN MATCHED AND (PartSRC.ParticipantName<> PartTarget.ParticipantName OR PartSRC.ParticipantCountry<>PartTarget.ParticipantCountry) THEN 
		UPDATE
		 SET 
			PartTarget.ParticipantName = PartSRC.ParticipantName,
			PartTarget.ParticipantCountry = ISNULL(PartSRC.ParticipantCountry,'Uncoded')
--			OUTPUT GETDATE(),'ParticipantUpdate',Inserted.ParticipantID, Inserted.ParticipantCode,Inserted.ParticipantName,Inserted.ParticipantCountry INTO IBNR.map.LastMergedData
	 WHEN NOT MATCHED THEN 
		INSERT VALUES( PartSRC.ParticipantCode, PartSRC.ParticipantName, ISNULL(PartSRC.ParticipantCountry,'Uncoded') )
		OUTPUT GETDATE(),'ParticipantInsert',Inserted.ParticipantID, Inserted.ParticipantCode,Inserted.ParticipantName,Inserted.ParticipantCountry INTO IBNR.map.LastMergedData; 



----------------------------------------------------
-- Country
----------------------------------------------------

	MERGE INTO 
		IBNR.map.Country AS CountryTarget
	 USING (
			SELECT DISTINCT RISK_LOC_CTRY_NAME COLLATE database_default AS Country FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT WHERE RISK_LOC_CTRY_NAME IS NOT NULL AND RISK_LOC_CTRY_NAME NOT IN ('Not classified at this LEVEL','') 
			UNION
			SELECT DISTINCT ASSRD_CTRY COLLATE database_default AS Country FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT WHERE  ASSRD_CTRY IS NOT NULL AND ASSRD_CTRY NOT IN ('Not classified at this LEVEL','') 
			UNION 
			SELECT DISTINCT RiskLocationCountry COLLATE database_default AS Country FROM Earnings.dbo.TBL_EP_GP WHERE RiskLocationCountry IS NOT null
			) CountrySRC
		ON CountrySRC.Country = CountryTarget.Country COLLATE database_default
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(CountrySRC.Country)
		OUTPUT GETDATE(),'Country',Inserted.CountryID, Inserted.Country,NULL,NULL INTO IBNR.map.LastMergedData; 


----------------------------------------------------
-- PolicySource
----------------------------------------------------

	MERGE INTO 
		IBNR.map.PolicySource AS PolicySourceTarget
	 USING (
			SELECT DISTINCT POLICY_SOURCE COLLATE database_default AS PolicySource FROM EDW_PREPROD.dbo.ATT_PLCY_EDW WHERE POLICY_SOURCE NOT IN ('Not classified at this LEVEL','PROCEDE') 
			) PolicySourceSRC
		ON PolicySourceSRC.PolicySource = PolicySourceTarget.PolicySource COLLATE database_default
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(PolicySourceSRC.PolicySource)
		OUTPUT GETDATE(),'PolicySource',Inserted.PolicySourceID, Inserted.PolicySource,NULL,NULL INTO IBNR.map.LastMergedData; 



----------------------------------------------------
-- Direct Policy
----------------------------------------------------
/*
	MERGE INTO 
		IBNR.map.DirectPolicy AS PolicyTarget
	 USING (
			SELECT DISTINCT
				T1.PLCY_NBR COLLATE database_default AS PolicyNumber,
				Policy_Source COLLATE database_default AS PolicySource
			 FROM 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT t1 INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW T2 ON T1.MSTR_PLCY_CD=T2.MSTR_PLCY_CD
				INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING T3 ON T3.DIRECT_MSTR_PLCY_OID=t1.BE_ID
			) PolicySRC
		ON PolicySRC.PolicyNumber = PolicyTarget.PolicyNumber 
	 WHEN MATCHED AND PolicySRC.PolicySource<> PolicyTarget.PolicySource THEN 
		UPDATE
		 SET 
			PolicyTarget.PolicySource=PolicySRC.PolicySource 
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(PolicySRC.PolicyNumber, PolicySRC.PolicySource)
		OUTPUT GETDATE(),'Policy',Inserted.PolicyNumberID, Inserted.PolicyNumber,Inserted.PolicySource,NULL INTO IBNR.map.LastMergedData; 
*/


----------------------------------------------------
-- Actuarial Lob
----------------------------------------------------

	MERGE INTO 
		IBNR.map.ActuarialLob AS ActLobTarget
	 USING (SELECT DISTINCT ActuarialLob COLLATE database_default ActuarialLob FROM Earnings.dbo.tbl_ep_gp WHERE ISNULL(ActuarialLob,'Uncoded') <>'Uncoded'
			) ActLobSRC
		ON ActLobSRC.ActuarialLob = ActLobTarget.ActuarialLob 
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(ActLobSRC.ActuarialLob) 
		OUTPUT GETDATE(),'ActuarialLob',Inserted.ActuarialLobID, Inserted.ActuarialLob,NULL,NULL INTO IBNR.map.LastMergedData; 


----------------------------------------------------
-- Transaction ASLOB
----------------------------------------------------

	MERGE INTO 
		IBNR.map.TransactionASLOB AS AslobTarget
	 USING (SELECT DISTINCT TRANSACTION_ASLOB_CODE COLLATE database_default TransactionASLOB FROM EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB 
			WHERE END_DATE='9999-12-31' AND TRANSACTION_ASLOB_CODE<>'Not classified at this level'
			) AsLobSRC
		ON AslobSRC.TransactionASLOB = AslobTarget.TransactionASLOB 
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(AsLobSRC.TransactionASLOB)
		OUTPUT GETDATE(),'TransactionASLOB',Inserted.TransactionASLOBID, Inserted.TransactionASLOB,NULL,NULL INTO IBNR.map.LastMergedData; 



----------------------------------------------------
-- Transaction LOB
----------------------------------------------------

	MERGE INTO 
		IBNR.map.TransactionLOB AS LobTarget
	 USING (SELECT DISTINCT TRANSACTION_LINE_OF_BUSIN COLLATE database_default AS TransactionLob FROM EDW_PREPROD.dbo.MAP_TRANSACTION_LOB WHERE END_DATE='9999-12-31'
			 AND TRANSACTION_LINE_OF_BUSIN<>'Not classified at this level'
			) LobSRC
		ON LobSRC.TransactionLOB = LobTarget.TransactionLOB 
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(LobSRC.TransactionLOB)
		OUTPUT GETDATE(),'TransactionLOB',Inserted.TransactionLOBID, Inserted.TransactionLOB,NULL,NULL INTO IBNR.map.LastMergedData; 



----------------------------------------------------
-- Transaction Branch
----------------------------------------------------

	MERGE INTO 
		IBNR.map.TransactionBranch AS BranchTarget
	 USING (SELECT DISTINCT TXN_BRCH_CD COLLATE database_default AS TransactionBranchCode FROM EDW_PREPROD.dbo.MAP_TRX_BRCH WHERE END_DATE='9999-12-31'
			 AND TXN_BRCH_CD<>'Not classified at this level'
			) BranchSRC
		ON BranchSRC.TransactionBranchCode = BranchTarget.TransactionBranchCode
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(BranchSRC.TransactionBranchCode)
		OUTPUT GETDATE(),'TransactionBranchCode',Inserted.TransactionBranchID, Inserted.TransactionBranchCode,NULL,NULL INTO IBNR.map.LastMergedData; 
 

----------------------------------------------------
-- State Code
----------------------------------------------------

	MERGE INTO 
		IBNR.map.StateCode AS StateTarget
	 USING (SELECT RISK_LOC_ST_CD COLLATE database_default StateCode FROM EDW_PREPROD.dbo.ATT_RISK_LOC_ST WHERE END_DATE='9999-12-31' AND RISK_LOC_ST_CD<>'Not classified at this level') StateSRC
		ON StateSRC.StateCode = StateTarget.StateCode
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(StateSRC.StateCode)
		OUTPUT GETDATE(),'StateCode',Inserted.StateCodeID, Inserted.StateCode,NULL,NULL INTO IBNR.map.LastMergedData; 



----------------------------------------------------
-- FinProdGroup
----------------------------------------------------

	MERGE INTO 
		IBNR.map.FinProdGroup AS FinProdTarget
	 USING (SELECT DISTINCT FINPRODGROUP COLLATE database_default FinProdGroup FROM EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING 
			WHERE ISNULL(FinProdGroup,'') NOT IN ('','7085464') ) FinProdSRC
		ON FinProdSRC.FinProdGroup = FinProdTarget.FinProdGroup
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(FinProdSRC.FinProdGroup)
		OUTPUT GETDATE(),'FinProdGroup',Inserted.FinProdGroupID, Inserted.FinProdGroup,NULL,NULL INTO IBNR.map.LastMergedData; 




----------------------------------------------------
-- OnShore Flag
----------------------------------------------------

	MERGE INTO 
		IBNR.map.OnShoreFlag AS OnshoreTarget
	 USING (SELECT DISTINCT SIF_OIF COLLATE database_default OnShoreFlag FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
			WHERE ISNULL(SIF_OIF,'') NOT IN ('','Uncoded') ) OnShoreSRC
		ON OnShoreSRC.OnShoreFlag = OnshoreTarget.OnShoreFlag
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(OnShoreSRC.OnShoreFlag)
		OUTPUT GETDATE(),'OnShoreFlag',Inserted.OnShoreFlagID, Inserted.OnShoreFlag,NULL,NULL INTO IBNR.map.LastMergedData; 




----------------------------------------------------
-- SunT2Code
----------------------------------------------------

	MERGE INTO 
		IBNR.map.SunT2Code AS SunT2Target
	 USING (SELECT DISTINCT PLCY_PROD_DEPT_CD COLLATE database_default SunT2Code FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT
			WHERE ISNULL(PLCY_PROD_DEPT_CD,'') NOT IN ('','-9999','P1','Not classified at this level') AND END_DATE='9999-12-31'
			UNION
			SELECT 'ENER' AS SunT2Code
			UNION
			SELECT 'TRSM' AS SunT2Code
			UNION
			SELECT 'GEN' AS SunT2Code
			UNION
			SELECT 'RET' AS SunT2Code
			UNION
			SELECT 'USC2' AS SunT2Code
			UNION
			SELECT 'FGP' AS SunT2Code
			) SunT2SRC
		ON SunT2SRC.SunT2Code = SunT2Target.Sun_T2_Code
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(SunT2SRC.SunT2Code)
		OUTPUT GETDATE(),'SunT2Code',Inserted.SunT2CodeID, Inserted.Sun_T2_Code,NULL,NULL INTO IBNR.map.LastMergedData; 



----------------------------------------------------
-- SunT1Code
----------------------------------------------------

	MERGE INTO 
		IBNR.map.SunT1Code AS SunT1Target
	 USING (SELECT DISTINCT US_BUSINESS_TYPE_FLAG COLLATE DATABASE_DEFAULT AS SunT1Code FROM 	EDW_PREPROD.dbo.ATT_PLCY_EDW WHERE	US_BUSINESS_TYPE_FLAG IS NOT NULL	) SunT1SRC
		ON SunT1SRC.SunT1Code = SunT1Target.Sun_T1_Code
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(SunT1SRC.SunT1Code)
		OUTPUT GETDATE(),'SunT1Code',Inserted.SunT1CodeID, Inserted.Sun_T1_Code,NULL,NULL INTO IBNR.map.LastMergedData; 

----------------------------------------------------
-- AWW Policy Detail
----------------------------------------------------
/*
	MERGE INTO  
		IBNR.map.AwwDetail AS AwwTarget
	 USING (				
			SELECT DISTINCT 
				Att_Pol.PLCY_NBR COLLATE database_default AS PolicyNumber, 
				att_pol.MasterAffiliateFlag COLLATE database_default AS MasterAffiliateFlag, 
				aww_aff.AFFILIATE_BRANCH_CD COLLATE database_default AS  AFFILIATE_BRANCH_CD,
				aww_aff.AFFILIATE_DEPT_CD COLLATE database_default AS AFFILIATE_DEPT_CD,
				aww_aff.AFFILIATE_GL_T1CODE COLLATE database_default AS AFFILIATE_GL_T1CODE,
				CASE WHEN BRCH_GRP_NAME <>'USA' THEN 'INT' ELSE 'USA' END COLLATE database_default AS MasterRegion
			FROM 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT Pol INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_EDW Att_Pol 
					ON Pol.MSTR_PLCY_CD=Att_Pol.MSTR_PLCY_CD LEFT OUTER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aww_Aff ON att_pol.PLCY_NBR=Aww_aff.plcy_nbr 
			WHERE 
				att_pol.AwwFlag='Y'
			)  AwwSRC
		ON AwwSRC.PolicyNumber = AwwTarget.PolicyNumber
	 WHEN MATCHED AND (AwwSRC.MasterAffiliateFlag<> AwwTarget.MasterAffiliateFlag OR AwwSRC.AFFILIATE_BRANCH_CD<>AwwTarget.AFFILIATE_BRANCH_CD OR AwwSRC.AFFILIATE_DEPT_CD<>AwwTarget.AFFILIATE_DEPT_CD OR AwwSRC.AFFILIATE_GL_T1CODE<>AwwTarget.AFFILIATE_GL_T1CODE OR AwwSrc.MasterRegion<>AwwTarget.MasterRegion) THEN 
		UPDATE
		 SET 
			AwwTarget.MasterAffiliateFlag = AwwSRC.MasterAffiliateFlag,
			AwwTarget.AFFILIATE_BRANCH_CD = ISNULL(AwwSRC.MasterAffiliateFlag,'-9999'),
			AwwTarget.AFFILIATE_DEPT_CD = ISNULL(AwwSRC.AFFILIATE_BRANCH_CD,'-9999'),
			AwwTarget.AFFILIATE_GL_T1CODE = ISNULL(AwwSRC.AFFILIATE_GL_T1CODE,'-9999'),
			AwwTarget.MasterRegion = AwwSRC.MasterRegion
--			OUTPUT GETDATE(),'ParticipantUpdate',Inserted.ParticipantID, Inserted.ParticipantCode,Inserted.ParticipantName,Inserted.ParticipantCountry INTO IBNR.map.LastMergedData
	 WHEN NOT MATCHED THEN 
		INSERT VALUES( AwwSRC.PolicyNumber, AwwSRC.MasterAffiliateFlag,ISNULL(AwwSRC.AFFILIATE_BRANCH_CD,'-9999'),ISNULL(AwwSRC.AFFILIATE_DEPT_CD,'-9999'),ISNULL(AwwSrc.AFFILIATE_GL_T1CODE,'-9999'),AwwSRC.MasterRegion )
		OUTPUT GETDATE(),'AwwInsert',Inserted.AwwDetailID, Inserted.PolicyNumber,Inserted.MasterAffiliateFlag,Inserted.AFFILIATE_BRANCH_CD INTO IBNR.map.LastMergedData; 
*/

END
