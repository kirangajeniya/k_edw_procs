
CREATE VIEW rt.ZSE0DF00_StatisticsHeader
AS

/*****************************************************************************
**		Name:	rt.ZSE3DF00_StatisticsAmount.sql
**		Desc:	This script creates the rt.ZSE0DF00_StatisticsHeader view.
**
**		Date:	    	Author:			       Description:
**		----------	-----------------  ---------------------------------------
**		01/04/2016	Robert Mc Gonigle  Initial version.
**                                   AccuRev 1851. INC0257435, CCB #6085.
******************************************************************************/
  SELECT 
	     E0E0CD
      ,E0FANO
      ,E0NRGU
      ,E0COCD
      ,E0TRCD
      ,E0DJD1
      ,E0DJQ1
      ,E0FGTD
      ,E0FCRP
      ,E0UWYR
      ,E0E0C1
      ,E0E0C2
      ,E0MANU
      ,E0MASE
      ,E0MAEO
      ,E0EDNO
      ,E0SMTY
      ,E0CVAC
      ,E0E0FA
      ,E0E0FB
      ,E0E0FC
      ,E0E0F4
      ,E0E0F5
      ,E0E0F6
      ,E0E0F7
      ,E0E0F8
      ,E0E0F9
      ,E0MA2V
      ,E0MA3W
      ,E0MA3V
      ,E0E0F1
      ,E0E0F2
      ,E0E0F3
      ,E0DPCD
      ,E0MABN
      ,E0CYOR
      ,E0MA1W
      ,E0MA1V
      ,E0MA2W
      ,E0MAIO
      ,E0PNSN
      ,E0BRNC
      ,E0E0N1
      ,E0E0N2
      ,E0CNCD
      ,E0OGCU
      ,E0PRCO
      ,E0KPSQ
      ,E0MJCD
      ,E0MNCD
      ,E0MAIT FROM AW_SRC.genius.ZSE0DF00_StatisticsHeader (NOLOCK) WHERE deleted_from_source IS NULL


