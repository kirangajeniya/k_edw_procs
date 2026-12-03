



CREATE VIEW dbo.IBNR_History_Direct_Detail_COGNOS
AS
SELECT        
-- Begin change 2017-03-07
	--Main.SunPeriod,
	--LEFT(Main.SunPeriod, 4) + '/' + RIGHT(Main.SunPeriod, 2) AS Period, 
        Main.PartitionKey ,
        MapPeriodTable.SunPeriod ,
        MapPeriodTable.Period AS Period , 
-- end change 2017-03-07
        MapAllocSource.AllocationSource ,
        MapPolSource.PolicySource ,
        Main.PolicyNumber ,
        MapCedPol.CededPolicyNumber ,
        MapActLob.ActuarialLob ,
        MapInsurer.TransactionInsurerCode ,
        MapBranch.TransactionBranchCode ,
        MapSunT1.Sun_T1_Code ,
        MapSunT2.Sun_T2_Code ,
        Main.AssumedDirectFlag ,
        Main.PolicyYear ,
        MapASLOB.TransactionASLOB ,
        MapState.StateCode ,
        Main.TransactionICP ,
        Main.TransactionICPFlag ,
        Main.AccidentYear ,
        Main.AccidentQuarter ,
        Main.AccidentMonth ,
        Main.PolicyQuarter ,
        Main.PolicyMonth ,
        Main.Sol2Key ,
        Main.AwwFlag ,
        Main.MasterAffiliateFlag ,
        Main.AFFILIATE_BRANCH_CD ,
        Main.AFFILIATE_DEPT_CD ,
        Main.AFFILIATE_GL_T1CODE ,
        MapMasterRegion.Region AS MasterRegion ,
        NULL AS AffiliateRegion ,
        MapAssrdCountry.Country AS AssuredCountry ,
        MapRiskCountry.Country AS RiskLocationCountry ,
        MapFinProd.FinProdGroup ,
        MapLob.TransactionLob ,
        MapParticipant.ParticipantCode ,
        MapParticipant.ParticipantName ,
        MapParticipant.ParticipantCountry ,
        ISNULL(Main.CatCode, '') AS CatCode ,
        Main.CatAllocation ,
        Main.EarnPremUSD ,
        Main.EarnCededPremUSD ,
        NULL AS GroupTotal_EarnedPremUSD ,
        NULL AS GroupTotal_EarnedCededUSD ,
        NULL AS GroupTotal_GrossIBNR ,
        NULL AS GroupTotal_CededIBNR ,
        NULL AS GrossRatio ,
        NULL AS CededRatio ,
        Main.GrossIBNR ,
        Main.CededIBNR ,
        Main.AdhocAllocationFlag ,
        Main.PropCasFlag ,
        Main.AlaePercentage ,
        Main.LossPercentage ,
        Main.GrossAlaeIBNR ,
        Main.GrossLossIBNR ,
        Main.CededAlaeIBNR ,
        Main.CededLossIBNR ,
        MapOnShore.OnShoreFlag ,
        Main.GrossIBNROrigCur ,
        Main.CededIBNROrigCur ,
        OrigCurCode ,
        MBU ,
        L01 ,
        L02 ,
        L03 ,
        L04 ,
        L05 ,
        L06 ,
        L07 ,
        L08 ,
        L09 ,
        L10 ,
        GD1 ,
		Main.Rpt1CurCode,
		Main.GrossIbnrRpt1Cur,
		Main.CededIbnrRpt1Cur,
		Main.GD8
FROM    dbo.IBNR_History_Direct_Detail_Key AS Main
		LEFT OUTER JOIN map.PeriodTable MapPeriodTable ON MapPeriodTable.PartitionKey = Main.PartitionKey
		LEFT OUTER JOIN map.TransactionBranch AS MapBranch ON Main.TransactionBranchID = MapBranch.TransactionBranchID
		LEFT OUTER JOIN map.AllocationSource AS MapAllocSource ON Main.AllocationSourceID = MapAllocSource.AllocationSourceID
        LEFT OUTER JOIN map.ActuarialLob AS MapActLob ON Main.ActuarialLOBID = MapActLob.ActuarialLobID
        LEFT OUTER JOIN map.PolicySource AS MapPolSource ON Main.PolicySourceID = MapPolSource.PolicySourceID
        LEFT OUTER JOIN map.TransactionInsurer AS MapInsurer ON Main.TransactionInsurerID = MapInsurer.TransactionInsurerID
        LEFT OUTER JOIN map.SunT1Code AS MapSunT1 ON Main.SunT1CodeID = MapSunT1.SunT1CodeID
        LEFT OUTER JOIN map.SunT2Code AS MapSunT2 ON Main.SunT2CodeID = MapSunT2.SunT2CodeID
        LEFT OUTER JOIN map.StateCode AS MapState ON Main.StateCodeID = MapState.StateCodeID
		LEFT OUTER JOIN map.TransactionLob AS MapLob ON Main.TransactionLobID = MapLob.TransactionLobID
        LEFT OUTER JOIN map.TransactionASLOB AS MapASLOB ON Main.TransactionASLOBID = MapASLOB.TransactionASLOBID
		LEFT OUTER JOIN map.Country AS MapAssrdCountry ON Main.AssuredCountryID = MapAssrdCountry.CountryID
        LEFT OUTER JOIN map.Country AS MapRiskCountry ON Main.RiskLocationCountryID = MapRiskCountry.CountryID
        LEFT OUTER JOIN map.Region AS MapMasterRegion ON Main.MasterRegionID = MapMasterRegion.RegionID
        LEFT OUTER JOIN map.FinProdGroup AS MapFinProd ON Main.FinProdGroupID = MapFinProd.FinProdGroupID
        LEFT OUTER JOIN map.CededPolicy AS MapCedPol ON Main.CededPolicyNumberID = MapCedPol.CededPolicyID
        LEFT OUTER JOIN map.Participant AS MapParticipant ON Main.ParticipantID = MapParticipant.ParticipantID
        LEFT OUTER JOIN map.OnShoreFlag AS MapOnShore ON Main.OnShoreFlagID = MapOnShore.OnShoreFlagID 

		



