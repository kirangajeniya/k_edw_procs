


CREATE View dbo.VW_EarnedPremiumSummary_DragonGross As
SELECT
			PS.PolicySourceID,
			Earn.PolicyNumber,
			Earn.PolicyYear,
			Earn.PolicyQuarter,
			Earn.PolicyMonth,
			Earn.ActuarialLOB,
			Insurer.TransactionInsurerID,
			Branch.TransactionBranchID,
			Earn.Sun_T1_Code,
			Earn.Sun_T2_Code,
			AccidentYear,
			ASLOB.TransactionASLOBID,
			State.StateCodeID,
			FinProd.FinProdGroupID,
			TransactionICP,
			TransactionICPFlag,
			AssumedDirectFlag,
			SUM(Earn.EarnPremUSD) as EarnPremUSD,
			CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
			Sol2Key,
			AsrdCountry.CountryID AS AssuredCountryID,
			RiskCountry.CountryID AS RiskLocationCountryID,
			LOB.TransactionLobID,
			CAST(null as DECIMAL(5,4)) as AlaePercentage,
			CAST(null as DECIMAL(5,4)) as LossPercentage,
			OrigCurCode,
			SUM(Earn.EarnPremOrigCur) AS EarnPremOrigCur,
			MBU,
			L01, 
			L02,
			L03,
			Earn.AccidentYear as L04,
			L05,
			L06, 
			L07,
			L08,
			L09,
			L10,
			GD1,
			CAST(0 as FLOAT) as GrossLossRatio,
			CAST(0 as FLOAT) as GrossIbnrOrigCur 

		FROM  
			work.EarnedPremiumSummary Earn  JOIN
			IBNR.map.TransactionInsurer Insurer ON PolicySource='DRAGON' and Earn.TransactionInsurerCode=Insurer.TransactionInsurerCode  AND Earn.AwwFlag='N'   JOIN
			IBNR.map.PolicySource PS ON Earn.PolicySource=PS.PolicySource     JOIN
			IBNR.map.TransactionBranch Branch ON Earn.TransactionBranchCode=Branch.TransactionBranchCode AND Branch.TransactionBranchCode <>'LONDON' LEFT  JOIN
			IBNR.map.TransactionASLOB ASLOB ON Earn.TransactionASLOB=ASLOB.TransactionASLOB   LEFT  JOIN
			IBNR.map.TransactionLOB LOB ON Earn.TransactionLob=LOB.TransactionLOB  LEFT  JOIN
			IBNR.map.FinProdGroup FinProd ON Earn.FinProdGroup=FinProd.FinProdGroup    LEFT  JOIN
			IBNR.map.StateCode State ON Earn.StateCode=State.StateCode  LEFT  JOIN
			IBNR.map.Country AsrdCountry ON Earn.AssuredCountry=AsrdCountry.Country  LEFT  JOIN
			IBNR.map.Country RiskCountry ON Earn.RiskLocationCountry=RiskCountry.Country   LEFT  JOIN
			EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE T3 ON Earn.FinProdGroup=T3.FINANCIAL_PRODUCT_GRP 
		WHERE
			(Insurer.USA=1 OR (Branch.TransactionBranchCode IN ('BERMUDA','BDA') AND Earn.Sun_T2_Code NOT IN ('C9')))


		GROUP BY
			PS.PolicySourceID,
			Earn.PolicyNumber,
			Earn.PolicyYear,
			Earn.PolicyQuarter,
			Earn.PolicyMonth,
			Earn.ActuarialLOB,
			Insurer.TransactionInsurerID,
			Branch.TransactionBranchID,
			Earn.Sun_T1_Code,
			Earn.Sun_T2_Code,
			Earn.AccidentYear,
			ASLOB.TransactionASLOBID,
			State.StateCodeID,
			FinProd.FinProdGroupID,
			Earn.TransactionICP,
			Earn.TransactionICPFlag,
			Earn.AssumedDirectFlag,
			Earn.Sol2Key,
			AsrdCountry.CountryID,
			RiskCountry.CountryID,
			LOB.TransactionLobID,
			Earn.OrigCurCode,
			MBU,
			L01, 
			L02,
			L03,
			L05,
			L06, 
			L07,
			L08,
			L09,
			L10,
			GD1
		HAVING 
			SUM(Earn.EarnPremUSD) <>0	



