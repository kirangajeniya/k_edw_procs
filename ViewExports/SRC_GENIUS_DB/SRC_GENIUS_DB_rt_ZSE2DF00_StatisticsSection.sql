
CREATE VIEW rt.ZSE2DF00_StatisticsSection
AS

/*****************************************************************************
**		Name:	rt.ZSE2DF00_StatisticsSection.sql
**		Desc:	This script creates the rt.ZSE2DF00_StatisticsSection view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		01/04/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 1851. INC0257435, CCB #6085.
******************************************************************************/
  SELECT 
	     E2SFL4
      ,E2SFV4
      ,E2T2CD
      ,E2A1CD
      ,E2A2CD
      ,E2A3CD
      ,E2SFL1
      ,E2SFV1
      ,E2C2CD
      ,E2C3CD
      ,E2C4CD
      ,E2G1CD
      ,E2G2CD
      ,E2T1CD
      ,E2PRCO
      ,E2KPSQ
      ,E2RECD
      ,E2SXCD
      ,E2RGCD
      ,E2C1CD
      ,E2SFEN
      ,E2E2F8
      ,E2E2F2
      ,E2E2F3
      ,E2E2F4
      ,E2E2F5
      ,E2E2F6
      ,E2E2F7
      ,E2CTCC
      ,E2CTCO
      ,E2RTCD
      ,E2CVT1
      ,E2CVT2
      ,E2E2F1
      ,E2SFL5
      ,E2SFV5
      ,E2SFL6
      ,E2SFV6
      ,E2CVSQ
      ,E2CVEN
      ,E2SFL2
      ,E2SFV2
      ,E2SFL3
      ,E2SFV3
      ,E2E0CD
      ,E2E2CD
      ,E2FANO
      ,E2FBCD
      ,E2CVN3
      ,E2CVN4
      ,E2MANU
      ,E2MASE
      ,E2MAEO
      ,E2RKRS
      ,E2SDSQ FROM AW_SRC.genius.ZSE2DF00_StatisticsSection (NOLOCK) WHERE deleted_from_source IS NULL


