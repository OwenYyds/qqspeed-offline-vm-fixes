/*
 Navicat Premium Dump SQL

 Source Server         : localhost_3306
 Source Server Type    : MySQL
 Source Server Version : 80041 (8.0.41)
 Source Host           : localhost:3306
 Source Schema         : player

 Target Server Type    : MySQL
 Target Server Version : 80041 (8.0.41)
 File Encoding         : 65001

 Date: 26/05/2026 20:52:37
*/

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------
-- Table structure for auctioninfo
-- ----------------------------
DROP TABLE IF EXISTS `auctioninfo`;
CREATE TABLE `auctioninfo`  (
  `BidUin` bigint NULL DEFAULT 0,
  `BidPrice` int NULL DEFAULT 0,
  `BidNumber` int NULL DEFAULT 0,
  `CommodityId` int NOT NULL DEFAULT 0
) ENGINE = InnoDB CHARACTER SET = utf8mb3 COLLATE = utf8mb3_general_ci ROW_FORMAT = DYNAMIC;

-- ----------------------------
-- Records of auctioninfo
-- ----------------------------

-- ----------------------------
-- Table structure for auctionunpayinfo
-- ----------------------------
DROP TABLE IF EXISTS `auctionunpayinfo`;
CREATE TABLE `auctionunpayinfo`  (
  `BidUin` bigint NULL DEFAULT 0,
  `CommodityId` int NOT NULL DEFAULT 0,
  `BidPrice` int NULL DEFAULT 0,
  `ItemId` int NULL DEFAULT 0,
  `ItemAvailPeriod` int NULL DEFAULT 0,
  `ItemNumber` int NULL DEFAULT 0,
  PRIMARY KEY (`CommodityId`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb3 COLLATE = utf8mb3_general_ci ROW_FORMAT = DYNAMIC;

-- ----------------------------
-- Records of auctionunpayinfo
-- ----------------------------

-- ----------------------------
-- Table structure for basegametypestatus
-- ----------------------------
DROP TABLE IF EXISTS `basegametypestatus`;
CREATE TABLE `basegametypestatus`  (
  `Uin` bigint NOT NULL,
  `KartID` int NOT NULL DEFAULT 0,
  `SlideID` int NOT NULL DEFAULT 0,
  `SkateID0` int NOT NULL DEFAULT 0,
  `SkateID1` int NOT NULL DEFAULT 0
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci ROW_FORMAT = DYNAMIC;

-- ----------------------------
-- Records of basegametypestatus
-- ----------------------------
INSERT INTO `basegametypestatus` VALUES (10105, 12720, 0, 0, 0);

-- ----------------------------
-- Table structure for baseinfo
-- ----------------------------
DROP TABLE IF EXISTS `baseinfo`;
CREATE TABLE `baseinfo`  (
  `Uin` bigint NOT NULL,
  `NickName` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL,
  `Gender` int NOT NULL DEFAULT 0,
  `Country` int NOT NULL DEFAULT 0,
  `License` int NOT NULL DEFAULT 4,
  `Experience` bigint NOT NULL DEFAULT 99999999,
  `SuperMoney` bigint NOT NULL DEFAULT 1000000,
  `Money` int NOT NULL DEFAULT 30,
  `WinNum` int NOT NULL DEFAULT 0,
  `SecondNum` int NOT NULL DEFAULT 0,
  `ThirdNum` int NOT NULL DEFAULT 0,
  `TotalNum` int NOT NULL DEFAULT 0,
  `CurHonor` int NOT NULL DEFAULT 0,
  `TotalHonor` int NOT NULL DEFAULT 0,
  `TodayHonor` int NOT NULL DEFAULT 0,
  `RelaxTime` int NOT NULL DEFAULT 0,
  `MonthDurationBefor` int NOT NULL DEFAULT 0,
  `MonthDurationCur` int NOT NULL DEFAULT 0,
  `Charm` int NOT NULL DEFAULT 0,
  `DurationGame` int NOT NULL DEFAULT 0,
  `DanceExp` int NOT NULL DEFAULT 0,
  `Coupons` int NOT NULL DEFAULT 0,
  `Admiration` int NOT NULL DEFAULT 0,
  `LuckMoney` int NOT NULL DEFAULT 0,
  `TeamWorkExp` int NOT NULL DEFAULT 0,
  `AchievePoint` int NOT NULL DEFAULT 0,
  `RegTime` int NOT NULL DEFAULT 0,
  `Signature` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL,
  `SpeedCoin` int NULL DEFAULT NULL,
  `BugletTalk` int NULL DEFAULT NULL,
  `nitrogen` int NULL DEFAULT NULL,
  `admin` int NULL DEFAULT 0,
  `fps` int NULL DEFAULT 0,
  `gm` int NULL DEFAULT 0,
  `SecPwd` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL,
  `SecPwdStatus` int NULL DEFAULT 0,
  `UserHeads` int NULL DEFAULT 1,
  `UserHeadsBox` int NULL DEFAULT 0,
  `UserFloor` int NULL DEFAULT 1,
  `Verify` int NULL DEFAULT 0,
  `SkipFlag` int NULL DEFAULT 0,
  `SpeclEffect` int NULL DEFAULT 0,
  `AppellationType` int NULL DEFAULT NULL,
  `GmTime` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL,
  `QQ` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL,
  `Speaking` int NULL DEFAULT NULL,
  `KartLibaray` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL,
  `SwitchFlag1` int NULL DEFAULT 244775,
  `GameBan` int NULL DEFAULT NULL,
  `DaoHangLine` int NULL DEFAULT 0,
  PRIMARY KEY (`Uin`) USING BTREE,
  INDEX `Uin`(`Uin` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci ROW_FORMAT = DYNAMIC;

-- ----------------------------
-- Records of baseinfo
-- ----------------------------
INSERT INTO `baseinfo` VALUES (10105, '深大第一深情', 0, 0, 4, 100304999, 1215000, 169030, 0, 0, 0, 0, 0, 60000, 0, 0, 0, 0, 2940, 0, 0, 0, 0, 0, 0, 0, 0, NULL, NULL, NULL, NULL, 0, 1, 0, NULL, 0, 1, 0, 4, 0, 0, 0, 1, NULL, NULL, NULL, NULL, 244775, NULL, 0);

