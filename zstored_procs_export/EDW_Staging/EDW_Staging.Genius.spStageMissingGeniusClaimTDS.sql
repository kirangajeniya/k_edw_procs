-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: spStageMissingGeniusClaimTDS



CREATE PROCEDURE Genius.spStageMissingGeniusClaimTDS
AS
	/*****************************************************************************
	**		Name:	Genius.spStageMissingGeniusClaimTDS
	**		Desc:	Short term proc to load missing Genius Claims that failed audit 

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2019-11-29	Gray Eastaugh	Initial verstion
	******************************************************************************/
BEGIN

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 


CREATE TABLE #GeniusMissinigClaimFinal(	[CLM_CD] [float] NULL,	[CLM_TXN_HDR] [float] NULL,	[CLM_TXN_AMT] [float] NULL);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267588,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267588,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263644,6,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263409,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267911,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,4,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268333,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265730,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267465,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267907,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267923,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266955,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267830,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268041,2,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268041,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267834,2,3);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268039,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267588,2,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263644,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268528,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (264885,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267510,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265474,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267911,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,4,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265730,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268089,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268137,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266442,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267462,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267465,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267923,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266955,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267115,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267115,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267830,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268041,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267834,2,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267834,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263644,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263644,6,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (264885,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263934,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (264301,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265729,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266338,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268518,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267510,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265474,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,3,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265728,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265730,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265737,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268087,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267115,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267830,2,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267830,2,3);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267830,2,4);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267830,3,2);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267834,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263644,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263644,4,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263644,5,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (263934,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (264301,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267510,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267510,4,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265474,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,2,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,5,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266005,6,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268198,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (265735,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268089,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (266517,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267830,3,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (268041,1,1);
INSERT #GeniusMissinigClaimFinal ([CLM_CD], [CLM_TXN_HDR], [CLM_TXN_AMT]) VALUES (267834,2,1);


	CREATE TABLE #MAP_CLM_TRX_ASLOB(
		[ClaimMasterReference] [char](15) NOT NULL,
		[ClaimTitle] [char](45) NOT NULL,
		[TransactionDate] [decimal](7, 0) NOT NULL,
		[ClaimMasterCode] [decimal](9, 0) NOT NULL,
		[ClaimSectionCode] [decimal](3, 0) NOT NULL,
		[ClaimTransHdrCode] [decimal](5, 0) NOT NULL,
		[ClaimTransAmtCode] [decimal](3, 0) NOT NULL,
		[MasterNumber] [char](6) NOT NULL,
		[MasterSequence] [char](3) NOT NULL,
		[CoverageTypeCode] [char](4) NOT NULL,
		[ASLOB] [decimal](5, 0) NOT NULL,
		[FBFBSS] [char](2) NOT NULL,
		[FBFBSD] [char](3) NOT NULL,
		[FBFBCV] [char](3) NOT NULL
	);
	
	INSERT  INTO #MAP_CLM_TRX_ASLOB
			( ClaimMasterReference 
			 , ClaimTitle 
			  ,TransactionDate 
			  ,ClaimMasterCode 
			  ,ClaimSectionCode 
			  ,ClaimTransHdrCode 
			  ,ClaimTransAmtCode 
			  ,MasterNumber 
			  ,MasterSequence 
			  ,CoverageTypeCode 
			  ,ASLOB 
			  ,FBFBSS 
			  ,FBFBSD 
			  ,FBFBCV
			)
		SELECT     DISTINCT
			ZKFA.FAFAMR 
			, ZKFA.FAFATL
			, ZKG0.G0F3TD 
			, ZKFA.FAFANO 
			, ZKFB.FBFBCD 
			, ZKG0.G0F3CD 
			, ZKG3.G3F8CD 
			, ZKFA.FAFANU 
			, ZKFA.FAFASE 
			, ZKFB.FBFBCT 
			, CASE WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
					THEN '194'
					 WHEN ZUCO.COCVN1 = '110'  AND MAMNCD IN ( 'OCC' ) 
					 THEN '111'
					 WHEN ZUCO.COCVN1 = '110'  AND MAMNCD IN ( 'CM', 'OCR' ) 
					 THEN '112'
					 WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'OCC' ) 
					 THEN '171'
					 WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'CM', 'OCR' ) 
					 THEN '172'
					 WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'OCC' ) 
					 THEN '181'
					 WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'CM', 'OCR' ) 
					 THEN '182'
					 WHEN ZUCO.COCVN1 = '190' 
					 THEN '194'
					 ELSE ZUCO.COCVN1
					 END AS ASLOB 
			, ZKFB.FBFBSS
			, ZKFB.FBFBSD 
			, ZKFB.FBFBCV
		FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA        
				INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
					ON ZKFA.FAFANO = ZKFB.FBFANO
				INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
					ON ZKFB.FBFANO = ZKG0.G0FANO
						 AND ZKFB.FBFBCD = ZKG0.G0FBCD
				INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
					ON ZKG0.G0FANO = ZKG3.G3FANO
						 AND ZKG0.G0FBCD = ZKG3.G3FBCD
						 AND ZKG0.G0F3CD = ZKG3.G3F3CD
				INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
					ON ZKFA.FAFANU = ZUCO.COMANU
						 AND ZKFA.FAFASE = ZUCO.COMASE
						 AND ZKFB.FBFBCT = ZUCO.COCTCO
						 AND ZKFB.FBFBSS = ZUCO.CORKRS
						 AND ZKFB.FBFBSD = ZUCO.COSDSQ
						 AND ZKFB.FBFBCV = ZUCO.COCVSQ
				INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
					ON ZUCO.COMANU = ZUMA.MAMANU
						 AND ZUCO.COMASE = ZUMA.MAMASE
						 AND maporf NOT IN ( 'C007828/001',  'C007829/001', 'C008552/001' )
					   AND ZKFB.FBFBCV <> ''
					   AND COCVN1 <> '0'
		WHERE
				CAST(ZKFA.FAFANO AS VARCHAR(20)) + '_' + CAST(ZKG0.G0F3CD AS VARCHAR(20)) + '_' + CAST(ZKG3.G3F8CD AS VARCHAR(20)) IN 
				(
				SELECT 
					CAST(CLM_CD AS VARCHAR(20)) + '_' + CAST(CLM_TXN_HDR AS VARCHAR(20)) + '_' + CAST(CLM_TXN_AMT AS VARCHAR(20))
				FROM 
					#GeniusMissinigClaimFinal
				);

	INSERT  INTO #MAP_CLM_TRX_ASLOB
			( ClaimMasterReference ,
			  ClaimTitle ,
			  TransactionDate ,
			  ClaimMasterCode ,
			  ClaimSectionCode ,
			  ClaimTransHdrCode ,
			  ClaimTransAmtCode ,
			  MasterNumber ,
			  MasterSequence ,
			  CoverageTypeCode ,
			  ASLOB ,
			  FBFBSS ,
			  FBFBSD ,
			  FBFBCV
			)
			SELECT     DISTINCT
					ZKFA.FAFAMR 
					, ZKFA.FAFATL
					, ZKG0.G0F3TD
					, ZKFA.FAFANO
					, ZKFB.FBFBCD
					, ZKG0.G0F3CD
					, ZKG3.G3F8CD
					, ZKFA.FAFANU
					, ZKFA.FAFASE
					, ZKFB.FBFBCT
					, CASE  WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
							THEN '194'
							WHEN ZUCO.COCVN1 = '110' AND MAMNCD IN ( 'OCC' ) 
							THEN '111'
							WHEN ZUCO.COCVN1 = '110' AND MAMNCD IN ( 'CM', 'OCR' ) 
							THEN '112'
							WHEN ZUCO.COCVN1 = '170'AND MAMNCD IN ( 'OCC' ) 
							THEN '171'
							WHEN ZUCO.COCVN1 = '170'  AND MAMNCD IN ( 'CM', 'OCR' ) 
							THEN '172'
							WHEN ZUCO.COCVN1 = '180' AND MAMNCD IN ( 'OCC' ) 
							THEN '181'
							WHEN ZUCO.COCVN1 = '180'  AND MAMNCD IN ( 'CM', 'OCR' ) 
							THEN '182'
							WHEN ZUCO.COCVN1 = '190' 
							THEN '194'
							ELSE ZUCO.COCVN1
							END
					, ZKFB.FBFBSS 
					, ZKFB.FBFBSD 
					, ZKFB.FBFBCV
			FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
						INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
							ON ZKFA.FAFANO = ZKFB.FBFANO
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
							ON ZKFB.FBFANO = ZKG0.G0FANO
							   AND ZKFB.FBFBCD = ZKG0.G0FBCD
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
							ON ZKG0.G0FANO = ZKG3.G3FANO
							  AND ZKG0.G0FBCD = ZKG3.G3FBCD
							  AND ZKG0.G0F3CD = ZKG3.G3F3CD
						INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
							ON ZKFA.FAFANU = ZUCO.COMANU
							  AND ZKFA.FAFASE = ZUCO.COMASE
							  AND ZKFB.FBFBSS = ZUCO.CORKRS
							  AND ZKFB.FBFBSD = ZUCO.COSDSQ
						INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
							ON ZUCO.COMANU = ZUMA.MAMANU
							   AND ZUCO.COMASE = ZUMA.MAMASE
							   AND maporf NOT IN ('C007828/001','C007829/001', 'C008552/001' )
							   AND ZKFB.FBFBCV = ''
							   AND COCVN1 <> '0'
			WHERE
				CAST(ZKFA.FAFANO AS VARCHAR(20)) + '_' + CAST(ZKG0.G0F3CD AS VARCHAR(20)) + '_' + CAST(ZKG3.G3F8CD AS VARCHAR(20)) IN 
				(
				SELECT 
					CAST(CLM_CD AS VARCHAR(20)) + '_' + CAST(CLM_TXN_HDR AS VARCHAR(20)) + '_' + CAST(CLM_TXN_AMT AS VARCHAR(20))
				FROM 
					#GeniusMissinigClaimFinal
				);


	CREATE TABLE #MAP_CLM_TXN_ASLOB_ISSUES(
		[ClaimMasterReference] [char](15) NOT NULL,
		[ClaimTitle] [char](45) NOT NULL,
		[TransactionDate] [decimal](7, 0) NOT NULL,
		[ClaimMasterCode] [decimal](9, 0) NOT NULL,
		[ClaimSectionCode] [decimal](3, 0) NOT NULL,
		[ClaimTransHdrCode] [decimal](5, 0) NOT NULL,
		[ClaimTransAmtCode] [decimal](3, 0) NOT NULL,
		[MasterNumber] [char](6) NOT NULL,
		[MasterSequence] [char](3) NOT NULL,
		[CoverageTypeCode] [char](4) NOT NULL,
		[ASLOB] [decimal](5, 0) NULL,
		[FBFBSS] [char](2) NOT NULL,
		[FBFBSD] [char](3) NOT NULL,
		[FBFBCV] [char](3) NOT NULL,
		[MACNCD] [char](8) NOT NULL,
		[COPRCO] [char](6) NULL,
		[mamapc] [char](6) NOT NULL,
		[coctco] [char](4) NULL
	);

	INSERT INTO #MAP_CLM_TXN_ASLOB_ISSUES
			   ([ClaimMasterReference]
			   ,[ClaimTitle]
			   ,[TransactionDate]
			   ,[ClaimMasterCode]
			   ,[ClaimSectionCode]
			   ,[ClaimTransHdrCode]
			   ,[ClaimTransAmtCode]
			   ,[MasterNumber]
			   ,[MasterSequence]
			   ,[CoverageTypeCode]
			   ,[ASLOB]
			   ,[FBFBSS]
			   ,[FBFBSD]
			   ,[FBFBCV]
			   ,[MACNCD]
			   ,[COPRCO]
			   ,[mamapc]
			   ,[coctco])
		SELECT  ZKFA.FAFAMR 
				, ZKFA.FAFATL 
				, ZKG0.G0F3TD 
				, ZKFA.FAFANO 
				, ZKFB.FBFBCD 
				, ZKG0.G0F3CD 
				, ZKG3.G3F8CD 
				, ZKFA.FAFANU 
				, ZKFA.FAFASE 
				, ZKFB.FBFBCT 
				, ZUCO.COCVN1 
				, ZKFB.FBFBSS 
				, ZKFB.FBFBSD 
				, ZKFB.FBFBCV 
				, ZUMA.MACNCD 
				, ZUCO.COPRCO 
				, mamapc 
				, zuco.coctco
		FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
					INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
						ON ZKFA.FAFANO = ZKFB.FBFANO
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
						ON ZKFB.FBFANO = ZKG0.G0FANO
						 AND ZKFB.FBFBCD = ZKG0.G0FBCD
					INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
						ON ZKG0.G0FANO = ZKG3.G3FANO
						  AND ZKG0.G0FBCD = ZKG3.G3FBCD
						  AND ZKG0.G0F3CD = ZKG3.G3F3CD
					INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
						ON ZKFA.FAFANU = ZUMA.MAMANU
							AND ZKFA.FAFASE = ZUMA.MAMASE

					LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
						ON ZKFA.FAFANU = ZUCO.COMANU
						  AND ZKFA.FAFASE = ZUCO.COMASE
						  AND ZKFB.FBFBCT = ZUCO.COCTCO
						  AND ZKFB.FBFBSS = ZUCO.CORKRS
						  AND ZKFB.FBFBSD = ZUCO.COSDSQ
						  AND ZKFB.FBFBCV = ZUCO.COCVSQ

			WHERE   ( ZUMA.MACNCD IN ( 'AWAU', 'NUIC' ) )
					AND (ZUCO.COCVN1 IS NULL)
				AND					
				CAST(ZKFA.FAFANO AS VARCHAR(20)) + '_' + CAST(ZKG0.G0F3CD AS VARCHAR(20)) + '_' + CAST(ZKG3.G3F8CD AS VARCHAR(20)) IN 
				(
				SELECT 
					CAST(CLM_CD AS VARCHAR(20)) + '_' + CAST(CLM_TXN_HDR AS VARCHAR(20)) + '_' + CAST(CLM_TXN_AMT AS VARCHAR(20))
				FROM 
					#GeniusMissinigClaimFinal
				);


	INSERT  INTO #MAP_CLM_TRX_ASLOB
			( ClaimMasterReference 
			  , ClaimTitle
			  , TransactionDate 
			  , ClaimMasterCode 
			  , ClaimSectionCode 
			  , ClaimTransHdrCode 
			  , ClaimTransAmtCode 
			  , MasterNumber 
			  , MasterSequence 
			  , CoverageTypeCode 
			  , ASLOB 
			  , FBFBSS 
			  , FBFBSD 
			  , FBFBCV
			)
			SELECT 
					ZKFA.FAFAMR 
					, ZKFA.FAFATL 
					, ZKG0.G0F3TD 
					, ZKFA.FAFANO 
					, ZKFB.FBFBCD 
					, ZKG0.G0F3CD 
					, ZKG3.G3F8CD 
					, ZKFA.FAFANU 
					, ZKFA.FAFASE 
					, zuco.coctco 
					, CASE	WHEN ZUCO.COCVN1 = '170' AND zuco.coctco = 'CAPM' 
							THEN '194'	
							 WHEN ZUCO.COCVN1 = '110'   AND MAMNCD IN ( 'OCC' ) 
							 THEN '111' 
							 WHEN ZUCO.COCVN1 = '110'   AND MAMNCD IN ( 'CM', 'OCR' ) 
							 THEN '112' 
						 	 WHEN ZUCO.COCVN1 = '170'   AND MAMNCD IN ( 'OCC' ) 
							 THEN '171' 
							 WHEN ZUCO.COCVN1 = '170'   AND MAMNCD IN ( 'CM', 'OCR' ) 
							 THEN '172' 
							 WHEN ZUCO.COCVN1 = '180'   AND MAMNCD IN ( 'OCC' ) 
							 THEN '181'
							 WHEN ZUCO.COCVN1 = '180'   AND MAMNCD IN ( 'CM', 'OCR' ) 
							 THEN '182'
							 WHEN ZUCO.COCVN1 = '190' 
							 THEN '194'
							 ELSE ZUCO.COCVN1
							 END 
					, ZKFB.FBFBSS 
					, ZKFB.FBFBSD 
					, cocvsq 
			FROM    SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
						INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB 
							ON ZKFA.FAFANO = ZKFB.FBFANO
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
							ON ZKFB.FBFANO = ZKG0.G0FANO
							   AND ZKFB.FBFBCD = ZKG0.G0FBCD
						INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
							ON ZKG0.G0FANO = ZKG3.G3FANO
							  AND ZKG0.G0FBCD = ZKG3.G3FBCD
							  AND ZKG0.G0F3CD = ZKG3.G3F3CD
						INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
							ON ZKFA.FAFANU = ZUMA.MAMANU
							  AND ZKFA.FAFASE = ZUMA.MAMASE
						LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
							ON ZKFA.FAFANU = ZUCO.COMANU
							  AND ZKFA.FAFASE = ZUCO.COMASE
							  AND ZKFB.FBFBSS = ZUCO.CORKRS
							  AND ZKFB.FBFBSD = ZUCO.COSDSQ
			WHERE   ( ZUMA.MACNCD IN ( 'AWAU', 'NUIC' ) )
					AND fafamr IN ( SELECT DISTINCT   claimmasterreference FROM    #MAP_CLM_TXN_ASLOB_ISSUES )
					AND ( COPRCO = 'CASGP'
						  AND COCTCO = 'OPLP'
						  OR COPRCO = 'CASGU'
						  AND COCTCO = 'OPLP'
						  OR COPRCO = 'CASHU'
						  AND COCTCO = 'PREM'
						  OR COPRCO = 'CASPU'
						  AND COCTCO = 'PREM'
						  OR COPRCO = 'CASPP'
						  AND COCTCO = 'PREM'
						)
				AND					CAST(ZKFA.FAFANO AS VARCHAR(20)) + '_' + CAST(ZKG0.G0F3CD AS VARCHAR(20)) + '_' + CAST(ZKG3.G3F8CD AS VARCHAR(20)) IN 
				(
				SELECT 
					CAST(CLM_CD AS VARCHAR(20)) + '_' + CAST(CLM_TXN_HDR AS VARCHAR(20)) + '_' + CAST(CLM_TXN_AMT AS VARCHAR(20))
				FROM 
					#GeniusMissinigClaimFinal
				);

			UPDATE ctaslob
				SET ASLOB = '0'
			FROM 
				#MAP_CLM_TRX_ASLOB ctaslob
			inner join 
				SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
			on 
				MAMANU = ctaslob.MasterNumber and MAMASE = ctaslob.MasterSequence
			inner join 
				EDW_Staging.dbo._USBranchMappings bm
			on 
				bm.Branch = MAMABN
			WHERE 
				bm.BranchGroup <> 'USA';

CREATE TABLE #MAP_POLICY_DIRECT (
	[ASSMD_DIRECT_CD] [varchar](30)COLLATE SQL_Latin1_General_CP1_CI_AS,
	[RISK_LOC_ST_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[LOB_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[INSRD_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[INCEPT__1] [datetime] ,	
	[PLCY_SECT_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[PLCY_PROD_SECT_CD] [varchar](30)COLLATE SQL_Latin1_General_CP1_CI_AS,
	[MAPPOL_PK_ID] [int] IDENTITY (1,1) Primary Key);


CREATE TABLE #STG_CLM_TDS_TransactionBase(
	[ClaimsMasterCode] [decimal](9, 0) NOT NULL,
	[ClaimsSectionCode] [decimal](3, 0) NOT NULL,
	[ClaimsTrnHdrCode] [decimal](5, 0) NOT NULL,
	[ClaimsAmtCode] [decimal](3, 0) NOT NULL,
	[DirectMasterCode] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[DirectMasterSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[DirectSectionSeq] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Layer_CD] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[DirectSectionDetSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[DirectCovSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[RIMasterCode] [char](6) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[RIMasterSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[RISectionSeq] [char](2) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[RIAttachSeq] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[StatsHdrSeq] [decimal](9, 0) NOT NULL,
	[StatsSecSeq] [decimal](3, 0) NOT NULL,
	[PaymentDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[EntryDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimsDatePaidFrom] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimsDatePaidTo] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[PostingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ReportingDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[TransDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[OrigCurrency] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[TransAmtUSD] [decimal](15, 2) NOT NULL,
	[MvmtAmtUSD] [decimal](15, 2) NOT NULL,
	[TransAmtOrig] [decimal](15, 2) NOT NULL,
	[MvmtAmtOrig] [decimal](15, 2) NOT NULL,
	[OutstandingPayment] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[OutstandingType] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[FGUAmount] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[MvmtType2] [char](3) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[AuthStatus] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[OSStatus] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[Payee] [varchar](100) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimUserCode] [char](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[AmountRetainedFlag] [char](1) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[SectionCode] [varchar](14) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[SectionDetailCode] [varchar](17) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[CoverageCode] [varchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[PaymentAuthorizer] [char](10) COLLATE SQL_Latin1_General_CP1_CI_AS NOT NULL,
	[AuthorisedDate] [varchar](10) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[AuthorisedTime] [varchar](8) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	[ClaimTransactionASLOB] [decimal](5, 0) NOT NULL,
	[ClaimTransactionFXRate] [decimal](15, 8) NULL,
	[ICP] [decimal](18, 8) NULL,
	[ICPFlag] [varchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
) ;



INSERT INTO #STG_CLM_TDS_TransactionBase
           ([ClaimsMasterCode]
           ,[ClaimsSectionCode]
           ,[ClaimsTrnHdrCode]
           ,[ClaimsAmtCode]
           ,[DirectMasterCode]
           ,[DirectMasterSeq]
           ,[DirectSectionSeq]
           ,[Layer_CD]
           ,[DirectSectionDetSeq]
           ,[DirectCovSeq]
           ,[RIMasterCode]
           ,[RIMasterSeq]
           ,[RISectionSeq]
           ,[RIAttachSeq]
           ,[StatsHdrSeq]
           ,[StatsSecSeq]
           ,[PaymentDate]
           ,[EntryDate]
           ,[ClaimsDatePaidFrom]
           ,[ClaimsDatePaidTo]
           ,[PostingDate]
           ,[ReportingDate]
           ,[TransDate]
           ,[OrigCurrency]
           ,[TransAmtUSD]
           ,[MvmtAmtUSD]
           ,[TransAmtOrig]
           ,[MvmtAmtOrig]
           ,[OutstandingPayment]
           ,[OutstandingType]
           ,[FGUAmount]
           ,[MvmtType2]
           ,[AuthStatus]
           ,[OSStatus]
           ,[Payee]
           ,[ClaimUserCode]
           ,[AmountRetainedFlag]
           ,[SectionCode]
           ,[SectionDetailCode]
           ,[CoverageCode]
           ,[PaymentAuthorizer]
           ,[AuthorisedDate]
           ,[AuthorisedTime]
           ,[ClaimTransactionASLOB]
           ,[ClaimTransactionFXRate]
           ,[ICP]
           ,[ICPFlag])
SELECT DISTINCT ZKG0.G0FANO 
				, ZKG0.G0FBCD 
				, ZKG0.G0F3CD 
				, ISNULL(ZKG3.G3F8CD, '0')
				, ZKG0.G0MANU 
				, ZKG0.G0MASE 
				, ZKG0.G0RKRS 
				, ZKFB.FBK91C 
				, ZKFB.FBFBSD 
				, ZKFB.FBFBCV 
				, ZKG0.G0F3MN 
				, ZKG0.G0F3MS 
				, ZKG0.G0F3SS 
				, ZKG0.G0G0RI 
				, ZKG0.G0E0CD 
				, ZKG0.G0E2CD 
				, CASE WHEN ZKG0.G0G0PD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD),  2, 6))), 2)
						END 
				, CASE WHEN ZKG0.G0DJD1 = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0DJD1), 2, 6))), 4), 2) + '/'
								 + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0DJD1),2, 6))), 2) + '/20'
								 + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0DJD1), 2, 6))), 2)
						END 
				, CASE WHEN ZKG0.G0G0FD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 4), 2) + '/'                                                   
							 + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 2) + '/20'                                                
							 + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 2)
						END 
				, CASE WHEN ZKG0.G0G0DT = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT),2, 6))), 4), 2) + '/'                 
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT), 2, 6))), 2) + '/20'                                              
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT), 2, 6))), 2)
                                              
						END 
				,  CASE WHEN ZKG0.G0F3PD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD),2, 6))), 4), 2) + '/'                                                   
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD),2, 6))), 2) + '/20'                                                
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD), 2, 6))), 2)
                                              
						END 
				,  CASE WHEN ZKG0.G0F3RP = '0' 
						THEN '01/01/1900'
						ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
						END 
				, CASE WHEN ZKG0.G0F3TD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 4), 2) + '/'
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 2) + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 2)
						END 
				, ZKG0.G0F3OC
				, ISNULL(ZKG3.G3F8TB, '0')
				, ISNULL(ZKG3.G3F8MB, '0')
				, ISNULL(ZKG3.G3F8TO, '0')
				, ISNULL(ZKG3.G3F8MO, '0')
				, ISNULL(ZKG3.G3G3PO, '0')
				, ISNULL(ZKG3.G3GGOT, '') 
				, ISNULL(ZKG3.G3G3P2, '') 
				, ISNULL(ZKG3.G3G3M2, '')
				, ZKG0.G0CTHA 
				, ZKG0.G0G0P2 
				, edw_staging.dbo.IsNullOrBlank(ZKG0.G0G0PY, '-9999') 
				, ZKG0.G0T8ID 
				, ISNULL(ZKG3.G3E3F1, '0') 
				, CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(14), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C))
						ELSE RTRIM(CONVERT(VARCHAR(11), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS))
						END 
				,  CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(17), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C + ZKFB.FBFBSD))
						ELSE RTRIM(CONVERT(VARCHAR(14), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBFBSD))
						END 
				, CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(20), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C + ZKFB.FBFBSD + ZKFB.FBFBCV))
						ELSE RTRIM(CONVERT(VARCHAR(17), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBFBSD + ZKFB.FBFBCV))
						END 
				, CASE WHEN ZKG3.G3G3PO = '0' THEN 
				CASE WHEN LTRIM(RTRIM(ISNULL(lgc.LGCUSR, '-9999'))) = '' THEN '-9999' ELSE ISNULL(lgc.LGCUSR, '-9999') end
				ELSE ISNULL(ZKT7.T7T8ID, '-9999') END AS PaymentAuthorizer 
				, CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 
				CASE WHEN LGDTDT IS NULL 
				THEN '01/01/1900'
				else

				LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 2)
				END 
				ELSE
				CASE WHEN T7DJD1 IS NULL 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 2)
						END END 
						AS AuthorisedDate 
				, CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 

				( 
				CASE WHEN lglgtm IS NULL 
						THEN '00:00:00'
				ELSE 
				LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm)))) + CONVERT(VARCHAR(6), lglgtm), 2) + ':'
								+ RIGHT(LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm))))+ CONVERT(VARCHAR(6), lglgtm), 4), 2) + ':'
								+ RIGHT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm)))) + CONVERT(VARCHAR(6), lglgtm), 2) END )
				 else
				CASE WHEN T7ETIM IS NULL 
						THEN '00:00:00'
						ELSE ( LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM)))) + CONVERT(VARCHAR(6), T7ETIM), 2) + ':'
								+ RIGHT(LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM))))+ CONVERT(VARCHAR(6), T7ETIM), 4), 2) + ':'
								+ RIGHT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM)))) + CONVERT(VARCHAR(6), T7ETIM), 2) )
						END 
						END AS AuthorisedTime 
				, ISNULL(ASLOB.ASLOB, '0')
				, CAST(G0F3OA AS DECIMAL(15, 8)) 
				, CAST(0 AS DECIMAL(18, 8)) 
				, CAST('Uncoded' AS VARCHAR(20)) 
FROM    #MAP_CLM_TRX_ASLOB ASLOB
			RIGHT OUTER JOIN src_genius_db.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
				ON ASLOB.ClaimMasterCode = ZKG3.G3FANO
                   AND ASLOB.ClaimSectionCode = ZKG3.G3FBCD
                   AND ASLOB.ClaimTransHdrCode = ZKG3.G3F3CD
                   AND ASLOB.ClaimTransAmtCode = ZKG3.G3F8CD
			LEFT OUTER JOIN src_genius_db.dbo.ZKT7DF00_ClaimAuthEntries ZKT7
			INNER JOIN src_genius_db.dbo.ZKT8DF00_User ZKT8 
				ON ZKT7.T7T8ID = ZKT8.T8T8ID 
				ON ZKG3.G3FANO = ZKT7.T7FANO
                  AND ZKG3.G3FBCD = ZKT7.T7FBCD
                  AND ZKG3.G3F3CD = ZKT7.T7F3CD
			RIGHT OUTER JOIN src_genius_db.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
				ON ZKG3.G3FANO = ZKG0.G0FANO
                   AND ZKG3.G3FBCD = ZKG0.G0FBCD
                   AND ZKG3.G3F3CD = ZKG0.G0F3CD
			LEFT OUTER JOIN src_genius_db.dbo.ZKFBDF00_ClaimSection ZKFB 
				ON ZKG0.G0FANO = ZKFB.FBFANO
                   AND ZKG0.G0FBCD = ZKFB.FBFBCD
            LEFT OUTER JOIN src_genius_db.dbo.ZKFADF00_ClaimMaster ZKFA 
				ON ZKFB.FBFANO = ZKFA.FAFANO
				left outer join SRC_GENIUS_DB.dbo.ZKLGDF00 lgc
				on LGFANO = G0FANO and LGFBCD = G0FBCD and LGF3CD = G0F3CD
				left outer join SRC_GENIUS_DB.dbo.ZASRDF00_User reserveAuth_user
				on reserveAuth_user.SRUSER = lgc.LGCUSR
	WHERE 
				CAST(ZKFA.FAFANO AS VARCHAR(20)) + '_' + CAST(ZKG0.G0F3CD AS VARCHAR(20)) + '_' + CAST(ZKG3.G3F8CD AS VARCHAR(20)) IN 
				(
				SELECT 
					CAST(CLM_CD AS VARCHAR(20)) + '_' + CAST(CLM_TXN_HDR AS VARCHAR(20)) + '_' + CAST(CLM_TXN_AMT AS VARCHAR(20))
				FROM 
					#GeniusMissinigClaimFinal
				);

--DELETE #STG_CLM_TDS_TransactionBase WHERE ReportingDate>'10/31/2019';

	UPDATE 
		TDS
	SET 
		TDS.ReportingDate='12/27/2019', 
		TDS.EntryDate='12/27/2019', 
		TDS.TransDate='12/27/2019'
	FROM 
		#STG_CLM_TDS_TransactionBase TDS
	JOIN #GeniusMissinigClaimFinal Fix
		ON tds.ClaimsMasterCode=fix.CLM_CD
		AND tds.ClaimsTrnHdrCode=fix.CLM_TXN_HDR
		AND tds.ClaimsAmtCode=fix.CLM_TXN_AMT;

DELETE #STG_CLM_TDS_TransactionBase WHERE (CAST(ClaimsMasterCode AS VARCHAR(10)) + CAST(ClaimsTrnHdrCode AS VARCHAR(5)) + CAST(ClaimsAmtCode AS VARCHAR(5))) IN 
	(SELECT (CLM_CD  + CLM_TRN_HDR_CD + CLM_TRN_AMT_CD) AS ClmCd FROM EDW_Staging.Genius.TDS_Claims)



INSERT INTO EDW_Staging.Genius.TDS_Claims
(
    CLM_CD,
    SEC_CD,
    CLM_TRN_HDR_CD,
    CLM_TRN_AMT_CD,
    DIRECT_PLCY_CD,
    DIRECT_SECT_CD,
    DIRECT_SECT_DTL_CD,
    DIRECT_COV_CD,
    DIRECT_MSTR_PLCY_CD,
    DIRECT_MSTR_PLCY_SD_CD,
    RI_PLCY_CD,
    RI_SECT_CD,
    RI_ATTCH_SQ,
    ORIG_CURR,
    OUTSNG_PAYMNT,
    OUTSNG_TYP,
    FGU_AMT,
    CLM_MVMT_TYP2,
    STAT_HDR_SQ,
    STAT_SEC_SQ,
    PAYMNT_DT,
    ENTRY_DT,
    CLM_DT_PIAD_FROM,
    CLM_DT_PAID_TO,
    RPTNG_DT,
    POSTNG_DT,
    TRANS_DT,
    TRANS_AMT,
    MVMT_AMT,
    TRANS_AMT_USD,
    MVMT_AMT_USD,
    AUTH_STS,
    OS_STS,
    PAYEE_CD,
    CLM_USR_CD,
    AMT_RETAINED_FLAG,
    Genius_TRANS_DT,
    CLM_PMT_AUTH,
    CLM_PMT_AUTH_DATE,
    CLM_PMT_AUTH_TIME,
    CLM_TXN_ASLOB,
    ClaimTransactionFXRate,
    ICP,
    ICPFlag,
    hash_byte_audit_number,
    concatenated_audit_string,
    audit_number,
    edw_audit_number
)
SELECT     
    CAST(ClaimsMasterCode AS VARCHAR(40)) AS CLM_CD,
    CAST(ClaimsMasterCode AS VARCHAR(40)) + CAST(ClaimsSectionCode AS VARCHAR(40)) AS SEC_CD,
    CAST(ClaimsTrnHdrCode AS VARCHAR(40)) AS CLM_TRN_HDR_CD,
    CAST(ClaimsAmtCode AS VARCHAR(40)) AS CLM_TRN_AMT_CD,
	CAST(DirectMasterCode + DirectMasterSeq AS VARCHAR(40)) AS DIRECT_PLCY_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((SectionCode))),'')='' THEN '-9999' ELSE SectionCode END AS VARCHAR(40)) AS DIRECT_SECT_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((SectionDetailCode))),'')='' THEN '-9999' ELSE SectionDetailCode END AS VARCHAR(40)) AS DIRECT_SECT_DTL_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((CoverageCode))),'')='' THEN '-9999' ELSE CoverageCode END AS VARCHAR(20)) AS DIRECT_COV_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((CoverageCode))),'')='' THEN '-9999' ELSE CoverageCode END AS VARCHAR(20)) AS DIRECT_MSTR_PLCY_CD,
    CASE WHEN ISNULL(RTRIM(LTRIM((CoverageCode))),'')='' THEN '-9999' ELSE CoverageCode END AS DIRECT_MSTR_PLCY_SD_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim ( RIMasterCode + RIMasterSeq,'-9999') AS VARCHAR(40)) AS RI_PLCY_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim ( RIMasterCode + RIMasterSeq + RISectionSeq ,'-9999') AS VARCHAR(40)) AS RI_SECT_CD,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((RIAttachSeq))),'')='' THEN '-9999' ELSE LEFT(RIAttachSeq,1) END AS VARCHAR(5)) AS RI_ATTCH_SQ,
	CAST(OrigCurrency AS VARCHAR(40)) as    ORIG_CURR,
    CAST(OutstandingPayment AS VARCHAR(40)) AS OUTSNG_PAYMNT,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((OutstandingType))),'')='' THEN '-9999' ELSE RTRIM(LTRIM((OutstandingType))) END AS VARCHAR(40)) AS OUTSNG_TYP,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((FGUAmount))),'')='' THEN '-9999' ELSE FGUAmount END AS VARCHAR(40)) AS FGU_AMT,
    CAST(CASE WHEN ISNULL(RTRIM(LTRIM((MvmtType2))),'')='' THEN '-9999' ELSE MvmtType2 END AS VARCHAR(40)) as CLM_MVMT_TYP2,
    CAST(StatsHdrSeq AS VARCHAR(40)) AS STAT_HDR_SQ,
    CAST(StatsSecSeq AS VARCHAR(40)) AS STAT_SEC_SQ,
    CAST(CASE WHEN LEN(PaymentDate)<>10 THEN '1900M01D01' ELSE RIGHT(PaymentDate,4) + 'M' + SUBSTRING(PaymentDate,1,2) + 'D' + SUBSTRING(PaymentDate,4,2) END AS VARCHAR(40)) AS PAYMNT_DT,
    CAST(RIGHT(EntryDate,4) + 'M' + SUBSTRING(EntryDate,1,2) + 'D' + SUBSTRING(EntryDate,4,2) AS VARCHAR(40)) AS ENTRY_DT,
    CAST(CASE WHEN LEN(ClaimsDatePaidFrom) <> 10 THEN '1900M01D01' ELSE RIGHT(ClaimsDatePaidFrom,4) + 'M' + SUBSTRING(ClaimsDatePaidFrom,1,2) + 'D' + SUBSTRING(ClaimsDatePaidFrom,4,2) END AS VARCHAR(40)) AS CLM_DT_PIAD_FROM,
    CAST(CASE WHEN LEN(ClaimsDatePaidTo) <> 10 THEN '1900M01D01' ELSE RIGHT(ClaimsDatePaidTo,4) + 'M' + SUBSTRING(ClaimsDatePaidTo,1,2) + 'D' + SUBSTRING(ClaimsDatePaidTo,4,2) END AS VARCHAR(40)) as CLM_DT_PAID_TO,
    CAST(RIGHT(ReportingDate,4) + 'M' + SUBSTRING(ReportingDate,1,2) + 'D' + SUBSTRING(ReportingDate,4,2) AS VARCHAR(40)) AS RPTNG_DT,
    CAST(CASE WHEN LEN(PostingDate) <> 10 THEN '1900M01D01' ELSE RIGHT(PostingDate,4) + 'M' + SUBSTRING(PostingDate,1,2) + 'D' + SUBSTRING(PostingDate,4,2) END AS VARCHAR(40)) AS POSTNG_DT,
    CAST(EntryDate AS VARCHAR(40)) AS TRANS_DT,
    TransAmtOrig * -1 AS TRANS_AMT,
    MvmtAmtOrig * -1 AS MVMT_AMT,
    TransAmtUSD* -1 AS TRANS_AMT_USD,
    MvmtAmtUSD * -1 AS MVMT_AMT_USD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AuthStatus,'-9999') AS VARCHAR(40)) AS AUTH_STS,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (OSStatus,'-9999')  AS VARCHAR(40)) AS OS_STS,
    CAST(Payee AS VARCHAR(40)) AS  PAYEE_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (ClaimUserCode,'-9999') AS VARCHAR(40)) CLM_USR_CD,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AmountRetainedFlag,'-9999') AS VARCHAR(1)) AMT_RETAINED_FLAG,
    CAST(RIGHT(TransDate,4) + 'M' + SUBSTRING(TransDate,1,2)  AS VARCHAR(40)) AS Genius_TRANS_DT,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (PaymentAuthorizer,'-9999') AS VARCHAR(40)) AS CLM_PMT_AUTH,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AuthorisedDate,'-9999')  AS VARCHAR(40)) AS CLM_PMT_AUTH_DATE,
    CAST(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim (AuthorisedTime,'-9999') AS VARCHAR(40)) AS CLM_PMT_AUTH_TIME,
    CAST(ClaimTransactionASLOB AS VARCHAR(40)) AS CLM_TXN_ASLOB,
    ClaimTransactionFXRate,
    ICP,
    ICPFlag,
    NULL AS hash_byte_audit_number,
    NULL AS concatenated_audit_string,
    NULL AS audit_number,
    NULL AS edw_audit_number
FROM 
	#STG_CLM_TDS_TransactionBase;


    UPDATE EDW_Staging.genius.TDS_Claims
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(
                                                             SEC_CD,
															 CLM_TRN_HDR_CD,
															 CLM_TRN_AMT_CD
                                                         )
                                               ) AS VARCHAR(32)),
        concatenated_audit_string = CONCAT(
                                              SEC_CD,
                                              '_',
                                              CLM_TRN_HDR_CD,
                                              '_',
                                              CLM_TRN_AMT_CD
                                          )
	WHERE 1=1;



UPDATE  TDS
SET     ICP = CASE WHEN INSRD_CD IN ( 'NUIC', 'AWRE','AWAU', 'NUIC', 'AWACUS', 'AWRE'  )   THEN 0.0
                   WHEN INSRD_CD IN ( 'AWAR','AWAE','AWSP' )   THEN 0.85
                   WHEN INSRD_CD = 'AWAC'                  THEN 1.0
				   ELSE 0
					END 
       , ICPFLAG = 'Gross' COLLATE DATABASE_DEFAULT
FROM
	EDW_STAGING.Genius.TDS_Claims TDS
	JOIN EDW_PREPROD.dbo.map_policy_direct  POL ON TDS.DIRECT_PLCY_CD=POL.MSTR_PLCY_CD COLLATE DATABASE_DEFAULT
	AND pol.policy_source='GENIUS';

END





