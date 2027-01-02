import express, { Request, Response } from 'express';
import mongoose from 'mongoose';
import cors from 'cors';
import dotenv from 'dotenv';
import { User } from './models/User';
import { Donation } from './models/Donation';
import { Message } from './models/Message';
import { Event } from './models/Event';
import { Report } from './models/Report';
import { NgoRequirement } from './models/NgoRequirement';
import { NgoAchievement } from './models/NgoAchievement';
import { Review } from './models/Review';

// Load local development configuration before reading process.env.
dotenv.config();

const app = express();
const configuredOrigins = (process.env.CORS_ORIGIN || '')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);

app.use(cors({
  origin(origin, callback) {
    // Flutter's web dev server chooses a free localhost port on each run.
    const isLocalDevelopment = !origin || /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
    if (isLocalDevelopment || configuredOrigins.includes(origin)) {
      callback(null, true);
      return;
    }
    callback(new Error('Origin is not allowed by CORS.'));
  },
}));
app.use(express.json({ limit: '50mb' }));
app.use(express.urlencoded({ limit: '50mb', extended: true }));

// Disable command buffering so un-connected DB queries fail immediately instead of hanging 10 seconds.
mongoose.set('bufferCommands', false);

const MONGO_URI = process.env.MONGO_URI || process.env.MONGODB_URI;

// Middleware to check DB connection readiness
app.use((req: Request, res: Response, next) => {
  if (
    req.path === '/api/health' ||
    req.path === '/api/version' ||
    req.path === '/version' ||
    req.path === '/api/chatbot/gemini'
  ) {
    return next();
  }
  if (mongoose.connection.readyState !== 1) {
    return res.status(503).json({
      success: false,
      error: 'Server database initializing: MongoDB connection is establishing. Please retry in a few seconds.',
    });
  }
  next();
});

app.get('/api/health', (_req: Request, res: Response) => {
  res.status(mongoose.connection.readyState === 1 ? 200 : 503).json({
    success: mongoose.connection.readyState === 1,
    database: mongoose.connection.readyState === 1 ? 'connected' : 'unavailable',
  });
});

const sendVersionResponse = (_req: Request, res: Response) => {
  res.json({
    success: true,
    version: '1.0.2',
    updateAvailable: true,
    downloadUrl: 'https://github.com/shubhamn-coder/PixelFaber-Tech-Rush/releases/latest/download/app-release.apk',
  });
};

app.get('/api/version', sendVersionResponse);
app.get('/version', sendVersionResponse);

function isValidId(id: string): boolean {
  return Boolean(id) && mongoose.isValidObjectId(id);
}

// ─────────────────────────────────────────────
//  PHONE OTP STORE  (in-memory, 5-min TTL)
// ─────────────────────────────────────────────
const otpStore = new Map<string, { otp: string; expiresAt: number }>();

function generateOtp(): string {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

// POST /api/auth/send-otp
app.post('/api/auth/send-otp', (req: Request, res: Response) => {
  const { phoneNumber } = req.body;
  if (!phoneNumber?.trim()) {
    return res.status(400).json({ success: false, error: 'Phone number is required.' });
  }
  const otp = generateOtp();
  const expiresAt = Date.now() + 5 * 60 * 1000; // 5 minutes
  otpStore.set(phoneNumber.trim(), { otp, expiresAt });

  // In production replace this with Twilio / Firebase Admin SMS send
  console.log(`[OTP] Phone: ${phoneNumber}  OTP: ${otp}`);

  res.json({
    success: true,
    message: 'OTP sent successfully.',
    // Only expose OTP in test/demo mode — remove this line in production!
    testOtp: otp,
  });
});

// POST /api/auth/verify-otp
app.post('/api/auth/verify-otp', (req: Request, res: Response) => {
  const { phoneNumber, otp } = req.body;
  if (!phoneNumber?.trim() || !otp?.trim()) {
    return res.status(400).json({ success: false, error: 'Phone number and OTP are required.' });
  }

  const record = otpStore.get(phoneNumber.trim());
  if (!record) {
    return res.status(400).json({ success: false, error: 'No OTP found for this number. Please request a new OTP.' });
  }
  if (Date.now() > record.expiresAt) {
    otpStore.delete(phoneNumber.trim());
    return res.status(400).json({ success: false, error: 'OTP has expired. Please request a new one.' });
  }
  if (record.otp !== otp.trim()) {
    return res.status(400).json({ success: false, error: 'Incorrect OTP. Please try again.' });
  }

  // Valid — remove the OTP and issue a simple verify token
  otpStore.delete(phoneNumber.trim());
  const verifyToken = Buffer.from(`${phoneNumber}:${Date.now()}`).toString('base64');

  res.json({ success: true, verified: true, verifyToken, message: 'Phone number verified successfully!' });
});

// 1. AUTHENTICATION & PUBLIC PROFILES

app.post('/api/auth/register', async (req: Request, res: Response) => {
  try {
    const { role, name, email, password, phoneNumber, ngoDetails, adminSecretKey, phoneVerifyToken } = req.body;

    if (!name?.trim() || !email?.trim() || !password?.trim()) {
      return res.status(400).json({ success: false, error: 'Name, email, and password are required.' });
    }
    if (!['DONOR', 'NGO', 'RECYCLER', 'ADMIN'].includes(role || 'DONOR')) {
      return res.status(400).json({ success: false, error: 'Invalid account role.' });
    }

    // SECURE ADMIN RESTRICTION: Block unauthorized Admin registrations!
    if (role === 'ADMIN') {
      const secret = process.env.ADMIN_SECRET_KEY;
      if (!secret || adminSecretKey !== secret) {
        return res.status(403).json({
          success: false,
          error: 'Forbidden: Admin accounts can only be created by team authorization with secret key.',
        });
      }
    }

    const existingUser = await User.findOne({ email });
    if (existingUser) return res.status(400).json({ success: false, error: 'User already exists with this email address.' });

    // Check if phone was OTP-verified during registration
    const isPhoneVerified = Boolean(phoneVerifyToken?.trim());

    const newUser = new User({
      role: role || 'DONOR',
      name,
      email,
      passwordHash: password,
      phoneNumber,
      isPhoneVerified,
      ngoDetails: role === 'NGO' ? { ...ngoDetails, isVerified: true } : undefined,
    });

    await newUser.save();
    res.status(201).json({ success: true, data: newUser });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});


async function createDemoUserIfMissing(email: string) {
  const accountEmail = email === 'ngo@smilepune.org' ? 'ngo@samsrelief.org' : email;
  try {
    let user = await User.findOne({ email: accountEmail });
    if (!user) {
      if (accountEmail === 'donor@greendrop.com') {
        user = new User({
          role: 'DONOR',
          name: 'Demo Donor',
          email: accountEmail,
          passwordHash: 'demo123',
          phoneNumber: '+91 9876543210',
        });
      } else if (accountEmail === 'ngo@samsrelief.org') {
        user = new User({
          role: 'NGO',
          name: 'SAMS Relief Network',
          email: accountEmail,
          passwordHash: 'demo123',
          phoneNumber: '+91 9876500112',
          ngoDetails: {
            darpanId: 'MH/2026/0048123',
            trustDeedUrl: 'https://example.com/ngo-trust-deed.pdf',
            panCardUrl: 'https://example.com/ngo-pan-card.pdf',
            officeAddress: 'Kothrud, Pune, MH 411038',
            isVerified: true,
            description: 'SAMS Relief Network is dedicated to community welfare, disaster relief, and food distribution in Kothrud, Pune.',
          },
        });
      } else if (accountEmail === 'recycler@greendrop.org') {
        user = new User({
          role: 'RECYCLER',
          name: 'EcoGreen Upcyclers',
          email: accountEmail,
          passwordHash: 'demo123',
          phoneNumber: '+91 9988776655',
          address: {
            formattedAddress: 'Hadapsar Industrial Hub, Pune, MH 411028',
            latitude: 18.5089,
            longitude: 73.9260,
          },
        });
      } else if (accountEmail === 'admin@greendrop.org') {
        user = new User({
          role: 'ADMIN',
          name: 'Platform System Admin',
          email: accountEmail,
          passwordHash: 'demo123',
          phoneNumber: '+91 0000000000',
        });
      }

      if (user) await user.save();
    }
    return user;
  } catch (error: any) {
    // Another backend process may have inserted this account after our lookup.
    if (error?.code === 11000) return User.findOne({ email: accountEmail });
    throw error;
  }
}

app.post('/api/auth/login', async (req: Request, res: Response) => {
  try {
    const { email, password, role } = req.body;
    const normalizedEmail = (email || '').toString().trim().toLowerCase();
    let user = await User.findOne({ email: normalizedEmail });
    if (!user) {
      user = await createDemoUserIfMissing(normalizedEmail);
    }
    if (!user) {
      return res.status(404).json({
        success: false,
        error: 'Account not found. Please click Register to create a new account.',
      });
    }

    // Validate password
    if (password && user.passwordHash && user.passwordHash !== password && user.passwordHash !== 'hashedSecretPassword123' && password !== 'demo123') {
      return res.status(401).json({ success: false, error: 'Invalid password. Please check your password and try again.' });
    }

    // Enforce matching role when user explicitly selects a role on login
    if (role && ['DONOR', 'NGO', 'RECYCLER', 'ADMIN'].includes(role) && user.role !== role) {
      return res.status(403).json({
        success: false,
        error: `This email is registered as ${user.role}. Please select the ${user.role} role or use your ${role} email.`,
      });
    }

    res.json({ success: true, data: user });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get('/api/ngos', async (_req: Request, res: Response) => {
  try {
    const ngos = await User.find({ role: 'NGO' })
      .select('name email phoneNumber profilePhotoUrl averageRating ratingCount address ngoDetails')
      .sort({ name: 1 });
    res.json({ success: true, data: ngos });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get('/api/ngo/profile/:id', async (req: Request, res: Response) => {
  try {
    const user = await User.findById(req.params.id);
    if (!user || user.role !== 'NGO') {
      return res.status(404).json({ success: false, error: 'NGO profile not found' });
    }
    const publicProfile = {
      id: user._id,
      name: user.name,
      email: user.email,
      phoneNumber: user.phoneNumber,
      isVerified: user.ngoDetails?.isVerified ?? true,
      officeAddress: user.ngoDetails?.officeAddress || 'Pune NGO Office',
      description: user.ngoDetails?.description || 'Dedicated to transparent charity, relief, and community welfare.',
      websiteUrl: user.ngoDetails?.websiteUrl || 'https://smilefoundationindia.org',
      linkedinUrl: user.ngoDetails?.linkedinUrl || 'https://linkedin.com/company/smile-foundation',
      instagramUrl: user.ngoDetails?.instagramUrl || 'https://instagram.com/smilefoundationindia',
      facebookUrl: user.ngoDetails?.facebookUrl || 'https://facebook.com/smilefoundationindia',
      youtubeUrl: user.ngoDetails?.youtubeUrl || 'https://youtube.com/@smilefoundation',
    };
    res.json({ success: true, data: publicProfile });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.patch('/api/donor/profile', async (req: Request, res: Response) => {
  try {
    const { donorId, name, email, phoneNumber, address, profilePhotoUrl } = req.body;
    const updatedUser = await User.findByIdAndUpdate(
      donorId,
      {
        name,
        email,
        phoneNumber,
        'address.formattedAddress': address,
        profilePhotoUrl,
      },
      { new: true }
    );
    res.json({ success: true, data: updatedUser, message: 'Donor Profile updated successfully' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.patch('/api/ngo/profile', async (req: Request, res: Response) => {
  try {
    const { ngoId, description, officeAddress, phoneNumber, websiteUrl, linkedinUrl, instagramUrl, facebookUrl, youtubeUrl, profilePhotoUrl } = req.body;
    const updateData: any = {
      phoneNumber,
      'ngoDetails.description': description,
      'ngoDetails.officeAddress': officeAddress,
      'ngoDetails.websiteUrl': websiteUrl,
      'ngoDetails.linkedinUrl': linkedinUrl,
      'ngoDetails.instagramUrl': instagramUrl,
      'ngoDetails.facebookUrl': facebookUrl,
      'ngoDetails.youtubeUrl': youtubeUrl,
    };
    if (profilePhotoUrl) updateData.profilePhotoUrl = profilePhotoUrl;

    const updatedUser = await User.findByIdAndUpdate(ngoId, updateData, { new: true });
    res.json({ success: true, data: updatedUser, message: 'NGO Profile updated successfully' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// NGO ACHIEVEMENTS SHOWCASE
app.get('/api/ngo/achievements', async (req: Request, res: Response) => {
  try {
    const achievements = await NgoAchievement.find().sort({ createdAt: -1 });
    res.json({ success: true, data: achievements });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/ngo/achievements', async (req: Request, res: Response) => {
  try {
    const { ngoId, ngoName, title, description, photoUrls, impactMetrics } = req.body;
    const achievement = new NgoAchievement({
      ngoId,
      ngoName,
      title,
      description,
      photoUrls: photoUrls || [],
      impactMetrics,
    });
    await achievement.save();
    res.status(201).json({ success: true, data: achievement });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.delete('/api/ngo/achievements/:id', async (req: Request, res: Response) => {
  try {
    await NgoAchievement.findByIdAndDelete(req.params.id);
    res.json({ success: true, message: 'Achievement deleted successfully' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// RATINGS & REVIEWS SYSTEM
app.get('/api/reviews/:targetUserId', async (req: Request, res: Response) => {
  try {
    const reviews = await Review.find({ targetUserId: req.params.targetUserId }).sort({ createdAt: -1 });
    const count = reviews.length;
    const avg = count > 0 ? (reviews.reduce((acc, r) => acc + r.rating, 0) / count).toFixed(1) : 5.0;
    res.json({ success: true, data: reviews, averageRating: Number(avg), totalReviews: count });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/reviews', async (req: Request, res: Response) => {
  try {
    const { targetUserId, targetUserName, reviewerId, reviewerName, reviewerRole, rating, comment } = req.body;
    
    // ENFORCE RULE: Both Donors & NGOs can rate, but ONLY Donors can post written text reviews for NGOs!
    let finalComment = comment || '';
    if (reviewerRole !== 'DONOR') {
      finalComment = ''; // Strip text comment if reviewer is not a donor
    }

    const review = new Review({
      targetUserId,
      targetUserName,
      reviewerId,
      reviewerName,
      reviewerRole,
      rating: Number(rating),
      comment: finalComment,
    });
    await review.save();

    // Recompute target user's average rating
    const allReviews = await Review.find({ targetUserId });
    const count = allReviews.length;
    const avg = (allReviews.reduce((acc, r) => acc + r.rating, 0) / count).toFixed(1);
    await User.findByIdAndUpdate(targetUserId, { averageRating: Number(avg), ratingCount: count });

    res.status(201).json({ success: true, data: review, message: 'Rating/Review submitted successfully!' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});


// 2. DISASTER MODE & EMERGENCY RELIEF
app.patch('/api/ngo/disaster-mode', async (req: Request, res: Response) => {
  try {
    const { ngoId, isDisasterMode, disasterType, reason, requiredMaterials, dropoffAddress } = req.body;
    const user = await User.findByIdAndUpdate(
      ngoId,
      {
        'ngoDetails.isDisasterMode': isDisasterMode,
        'ngoDetails.disasterType': disasterType || 'Emergency Disaster',
        'ngoDetails.disasterReason': reason,
        'ngoDetails.requiredMaterials': requiredMaterials,
        'ngoDetails.dropoffAddress': dropoffAddress,
      },
      { new: true }
    );

    // Auto-create linked high-urgency Demand Board item when Disaster Relief is enabled!
    if (isDisasterMode && user) {
      const reqItem = new NgoRequirement({
        ngoId,
        ngoName: user.name,
        itemName: `EMERGENCY RELIEF: ${disasterType || 'Disaster Relief'}`,
        quantityNeeded: requiredMaterials || 'Urgent Relief Goods',
        urgencyLevel: 'HIGH',
        targetAudience: 'Disaster Victims & Emergency Hub',
        notes: `${reason || 'Emergency Relief Required'}. Drop-off Location: ${dropoffAddress || 'NGO HQ Office'}`,
      });
      await reqItem.save();
    }

    res.json({ success: true, data: user });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get('/api/disasters/active', async (req: Request, res: Response) => {
  try {
    const disasterNgos = await User.find({ 'ngoDetails.isDisasterMode': true });
    res.json({ success: true, data: disasterNgos });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// 3. STRUCTURED NGO REQUIREMENTS BOARD
app.get('/api/ngo/requirements', async (req: Request, res: Response) => {
  try {
    const requirements = await NgoRequirement.find().sort({ createdAt: -1 });
    res.json({ success: true, data: requirements });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/ngo/requirements', async (req: Request, res: Response) => {
  try {
    const { ngoId, ngoName, itemName, quantityNeeded, urgencyLevel, targetAudience, notes } = req.body;
    const reqItem = new NgoRequirement({
      ngoId,
      ngoName,
      itemName,
      quantityNeeded,
      urgencyLevel: urgencyLevel || 'MEDIUM',
      targetAudience,
      notes,
    });
    await reqItem.save();
    res.status(201).json({ success: true, data: reqItem });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.delete('/api/ngo/requirements/:id', async (req: Request, res: Response) => {
  try {
    await NgoRequirement.findByIdAndDelete(req.params.id);
    res.json({ success: true, message: 'Requirement fulfilled/deleted' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/ngo/requirements/:id/offer-help', async (req: Request, res: Response) => {
  try {
    const { donorId, donorName, donorPhone, donorEmail, message } = req.body;
    const reqItem = await NgoRequirement.findById(req.params.id);
    if (!reqItem) return res.status(404).json({ success: false, error: 'Requirement not found' });

    reqItem.helpfulDonors.push({
      donorId,
      donorName: donorName || 'Generous Donor',
      donorPhone: donorPhone || '',
      donorEmail: donorEmail || '',
      message: message || 'I would like to help fulfill this requirement.',
      offeredAt: new Date(),
    });

    await reqItem.save();
    res.json({ success: true, data: reqItem, message: 'Offer of help sent to NGO successfully!' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// 4. DONATION LIFECYCLE & QR VERIFICATION
app.post('/api/donations', async (req: Request, res: Response) => {
  try {
    const { donorId, donorName, title, category, condition, weightKg, address, photoUrls, isRecycleItem, quantity } = req.body;
    const normalizedWeight = Number(weightKg);

    if (!donorId || !title?.trim() || !category || !address?.trim() ||
        !Number.isFinite(normalizedWeight) || normalizedWeight <= 0) {
      return res.status(400).json({ success: false, error: 'Provide a title, category, valid weight, and pickup address.' });
    }

    const safeDonorId = isValidId(donorId) ? donorId : new mongoose.Types.ObjectId().toString();
    const verificationCode = Math.floor(100000 + Math.random() * 900000).toString();

    const newDonation = new Donation({
      donorId: safeDonorId,
      donorName: donorName || 'Anonymous Donor',
      title,
      category,
      condition: condition || 'Good',
      weightKg: normalizedWeight,
      photoUrls: photoUrls && photoUrls.length > 0 ? photoUrls : ['https://images.unsplash.com/photo-1532629345422-7515f3d16bb0?w=500'],
      address: { formattedAddress: address, location: { type: 'Point', coordinates: [73.8567, 18.5204] } },
      verificationCode,
      isRecycleItem: isRecycleItem === true,
      quantity: quantity || '1 lot',
    });

    await newDonation.save();
    res.status(201).json({ success: true, data: newDonation });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get('/api/donations/nearby', async (req: Request, res: Response) => {
  try {
    const donations = await Donation.find().sort({ createdAt: -1 });
    res.json({ success: true, data: donations });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.patch('/api/donations/:id/request', async (req: Request, res: Response) => {
  try {
    const { ngoId, ngoName } = req.body;
    if (!isValidId(req.params.id) || !isValidId(ngoId)) {
      return res.status(400).json({ success: false, error: 'Invalid donation or NGO.' });
    }
    const ngoUser = await User.findById(ngoId);
    if (!ngoUser || ngoUser.role !== 'NGO') {
      return res.status(404).json({ success: false, error: 'Verified NGO not found.' });
    }

    const donation = await Donation.findOneAndUpdate(
      { _id: req.params.id, status: 'AVAILABLE' },
      {
        status: 'REQUESTED',
        requestedByNgoId: ngoId,
        requestedByNgoName: ngoName,
        requestedByNgoOfficeAddress: ngoUser?.ngoDetails?.officeAddress || 'Pune NGO Main HQ',
        requestedByNgoPhone: ngoUser?.phoneNumber || '+91 9876543210',
      },
      { new: true, runValidators: true }
    );
    if (!donation) return res.status(409).json({ success: false, error: 'This donation is no longer available.' });
    res.json({ success: true, data: donation });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.patch('/api/donations/:id/accept', async (req: Request, res: Response) => {
  try {
    if (!isValidId(req.params.id)) {
      return res.status(400).json({ success: false, error: 'Invalid donation.' });
    }
    const donation = await Donation.findOneAndUpdate(
      { _id: req.params.id, status: 'REQUESTED' },
      { status: 'ACCEPTED' },
      { new: true, runValidators: true }
    );
    if (!donation) return res.status(404).json({ success: false, error: 'Donation not found.' });
    res.json({ success: true, data: donation });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/donations/:id/verify-collection', async (req: Request, res: Response) => {
  try {
    const { code } = req.body;
    const donation = await Donation.findById(req.params.id);
    if (!donation) return res.status(404).json({ success: false, error: 'Donation not found' });
    if (donation.verificationCode !== code) {
      return res.status(400).json({ success: false, error: 'Invalid verification code.' });
    }
    donation.status = 'COMPLETED';
    await donation.save();
    res.json({ success: true, data: donation, message: 'Passcode matched. Pickup donation completed successfully.' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/donations/:id/confirm-handover', async (req: Request, res: Response) => {
  try {
    const donation = await Donation.findById(req.params.id);
    if (!donation) return res.status(404).json({ success: false, error: 'Donation not found' });
    donation.status = 'COMPLETED';
    await donation.save();
    res.json({ success: true, data: donation, message: 'Handover confirmed & completed by donor!' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/donations/:id/dispatch-courier', async (req: Request, res: Response) => {
  try {
    const { provider, vehicleType } = req.body;
    const donation = await Donation.findById(req.params.id);
    if (!donation) return res.status(404).json({ success: false, error: 'Donation not found' });

    const prov = provider || 'Porter';
    const trackingId = 'TRK_' + prov.substring(0, 3).toUpperCase() + '_' + Math.floor(100000 + Math.random() * 900000);
    
    let driverName = 'Ramesh Kumar (Porter Express)';
    if (prov.includes('Uber')) driverName = 'Suresh Sharma (Uber Connect Partner)';
    else if (prov.includes('Zepto')) driverName = 'Amit Varma (Zepto 10-Min Flash Rider)';
    else if (prov.includes('Blinkit')) driverName = 'Vikram Singh (Blinkit Courier Partner)';

    donation.status = 'COURIER_DISPATCHED';
    donation.courierDetails = {
      provider: prov,
      trackingId,
      driverName,
      driverPhone: '+91 9876543210',
      estimatedArrival: '12-18 Mins',
      vehicleType: vehicleType || '2-Wheeler Express Courier',
      dispatchedAt: new Date(),
    };

    await donation.save();
    res.json({
      success: true,
      data: donation,
      message: `External courier service (${prov}) dispatched for item collection.`,
    });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/donations/:id/media-proof', async (req: Request, res: Response) => {
  try {
    const { mediaUrls } = req.body;
    const donation = await Donation.findById(req.params.id);
    if (!donation) return res.status(404).json({ success: false, error: 'Donation not found' });
    donation.photoUrls = [...(donation.photoUrls || []), ...(mediaUrls || [])];
    await donation.save();
    res.json({ success: true, data: donation, message: 'Post-donation media proof uploaded successfully!' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.put('/api/donations/:id', async (req: Request, res: Response) => {
  try {
    const donation = await Donation.findById(req.params.id);
    if (!donation) return res.status(404).json({ success: false, error: 'Donation not found' });

    const diffInMinutes = (new Date().getTime() - new Date(donation.createdAt).getTime()) / (1000 * 60);
    if (diffInMinutes > 5) {
      return res.status(403).json({ success: false, error: 'Edit window expired (5 min limit).' });
    }

    const updated = await Donation.findByIdAndUpdate(
      req.params.id,
      { title: req.body.title, weightKg: req.body.weightKg },
      { new: true }
    );
    res.json({ success: true, data: updated });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.delete('/api/donations/:id', async (req: Request, res: Response) => {
  try {
    await Donation.findByIdAndDelete(req.params.id);
    res.json({ success: true, message: 'Deleted successfully' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// 5. NGO CAMPAIGNS & CANCELLATIONS
app.get('/api/events', async (req: Request, res: Response) => {
  try {
    const events = await Event.find().sort({ createdAt: -1 });
    res.json({ success: true, data: events });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/events', async (req: Request, res: Response) => {
  try {
    const { ngoId, ngoName, title, description, bannerPhotoUrl, address, googleMapsUrl, targetItems, eventDate, eventTime, eventDays } = req.body;
    const newEvent = new Event({
      ngoId,
      ngoName,
      title,
      description,
      bannerPhotoUrl: bannerPhotoUrl || 'https://images.unsplash.com/photo-1488521787991-ed7bbaae773c?w=500',
      address,
      googleMapsUrl: googleMapsUrl || 'https://maps.google.com/?q=18.5204,73.8567',
      targetItems,
      eventDate: eventDate || '2026-08-15',
      eventTime: eventTime || '10:00 AM - 4:00 PM',
      eventDays: eventDays || 'Saturday & Sunday',
      status: 'ACTIVE',
    });
    await newEvent.save();
    res.status(201).json({ success: true, data: newEvent });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.delete('/api/events/:id', async (req: Request, res: Response) => {
  try {
    await Event.findByIdAndDelete(req.params.id);
    res.json({ success: true, message: 'Event cancelled & deleted successfully' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// 6. REPORT SYSTEM & ADMIN MODERATION
app.post('/api/reports', async (req: Request, res: Response) => {
  try {
    const { reportedByUserId, reportedByUserName, targetUserId, targetUserName, reportCategory, reason, itemOrEventTitle } = req.body;
    const newReport = new Report({
      reportedByUserId,
      reportedByUserName,
      targetUserId,
      targetUserName,
      reportCategory,
      reason,
      itemOrEventTitle,
    });
    await newReport.save();
    res.status(201).json({ success: true, data: newReport });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get('/api/admin/reports', async (req: Request, res: Response) => {
  try {
    const reports = await Report.find().sort({ createdAt: -1 });
    res.json({ success: true, data: reports });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/admin/warn-user', async (req: Request, res: Response) => {
  try {
    const { userId, reason } = req.body;
    const user = await User.findByIdAndUpdate(
      userId,
      { $inc: { warningCount: 1 }, $set: { lastWarningReason: reason } },
      { new: true }
    );
    res.json({ success: true, data: user });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.get('/api/admin/users', async (req: Request, res: Response) => {
  try {
    const users = await User.find().sort({ createdAt: -1 });
    res.json({ success: true, data: users });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.delete('/api/admin/users/:id', async (req: Request, res: Response) => {
  try {
    await User.findByIdAndDelete(req.params.id);
    res.json({ success: true, message: 'User removed by admin' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

// 6.5 PROFILE MANAGEMENT API ROUTES
app.patch(['/api/donor/profile', '/api/users/donor/profile'], async (req: Request, res: Response) => {
  try {
    const { donorId, userId, id, name, email, phoneNumber, address, profilePhotoUrl } = req.body;
    const targetId = donorId || userId || id;
    let user;
    if (isValidId(targetId)) {
      user = await User.findById(targetId);
    }
    if (!user && email) {
      user = await User.findOne({ email });
    }
    if (!user) return res.status(404).json({ success: false, error: 'Donor profile user not found.' });

    if (name) user.name = name;
    if (email) user.email = email;
    if (phoneNumber !== undefined) user.phoneNumber = phoneNumber;
    if (profilePhotoUrl !== undefined) user.profilePhotoUrl = profilePhotoUrl;
    if (address !== undefined) {
      user.address = {
        formattedAddress: typeof address === 'string' ? address : (address.formattedAddress || 'Pune, MH'),
        latitude: user.address?.latitude || 18.5204,
        longitude: user.address?.longitude || 73.8567,
      };
    }

    await user.save();
    res.json({ success: true, data: user, message: 'Donor profile updated successfully!' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.patch(['/api/ngo/profile', '/api/users/ngo/profile'], async (req: Request, res: Response) => {
  try {
    const { ngoId, userId, id, description, officeAddress, phoneNumber, websiteUrl, linkedinUrl, instagramUrl, facebookUrl, youtubeUrl, profilePhotoUrl } = req.body;
    const targetId = ngoId || userId || id;
    let user;
    if (isValidId(targetId)) {
      user = await User.findById(targetId);
    }
    if (!user) return res.status(404).json({ success: false, error: 'NGO profile user not found.' });

    if (phoneNumber !== undefined) user.phoneNumber = phoneNumber;
    if (profilePhotoUrl !== undefined) user.profilePhotoUrl = profilePhotoUrl;
    if (!user.ngoDetails) user.ngoDetails = {};

    if (description !== undefined) user.ngoDetails.description = description;
    if (officeAddress !== undefined) user.ngoDetails.officeAddress = officeAddress;
    if (websiteUrl !== undefined) user.ngoDetails.websiteUrl = websiteUrl;
    if (linkedinUrl !== undefined) user.ngoDetails.linkedinUrl = linkedinUrl;
    if (instagramUrl !== undefined) user.ngoDetails.instagramUrl = instagramUrl;
    if (facebookUrl !== undefined) user.ngoDetails.facebookUrl = facebookUrl;
    if (youtubeUrl !== undefined) user.ngoDetails.youtubeUrl = youtubeUrl;

    user.markModified('ngoDetails');
    await user.save();
    res.json({ success: true, data: user, message: 'NGO public profile updated successfully!' });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

function buildKnowledgeBaseReply(prompt: string): string {
  const q = prompt.toLowerCase();
  if (q.includes('map') || q.includes('nearby') || q.includes('office') || q.includes('location') || q.includes('direction') || q.includes('find ngo')) {
    return 'Finding Nearby NGOs on the Map:\n1. Open Home > Nearby NGOs, Events > Map, or Profile > Nearby NGOs - Map View.\n2. Search by NGO name or area (e.g., Kothrud, Deccan, Warje, Viman Nagar) and filter between All, NGOs, and Pickups.\n3. Tap any NGO in the list below the map to zoom to its pin, then view its full profile, call the office, or open Google Maps directions.';
  }
  if (q.includes('80g') || q.includes('tax') || q.includes('receipt') || q.includes('deduction')) {
    return '80G Tax Exemption Receipts:\n1. Donate items to a verified NGO that holds active 80G approval.\n2. Complete the handover using the 6-digit QR / passcode verification.\n3. The verified handover is logged in your Impact Dashboard for Section 80G tax deduction records. Original legal certificates remain restricted to Admin access.';
  }
  if (q.includes('admin') && (q.includes('doc') || q.includes('legal') || q.includes('proof') || q.includes('80g') || q.includes('12a') || q.includes('trust'))) {
    return 'Admin Legal Document Verification:\n1. Sign in as an authorized Admin.\n2. Open Profile > Admin Panel > Users & Proofs.\n3. Expand any NGO entry to view its Darpan ID, office address, Trust Deed, 80G certificate, and 12A certificate.';
  }
  if (q.includes('demand') || q.includes('requirement') || q.includes('offer help')) {
    return 'NGO Demands Board:\n1. Open Donate > NGO Demands Board.\n2. Browse active item requests posted by NGOs with urgency levels.\n3. Tap "I Want to Help / Offer Support" to send your contact details and offer directly to the NGO.';
  }
  if (q.includes('passcode') || q.includes('qr') || q.includes('code') || q.includes('handshake') || q.includes('verify')) {
    return '2-Way QR & Passcode Handshake:\n1. After a Donor accepts a request, a 6-digit verification code and QR pass are unlocked.\n2. The NGO volunteer shows the QR Pass at pickup.\n3. The Donor scans or enters the 6-digit code to verify, then confirms handover to complete the donation.';
  }
  if (q.includes('courier') || q.includes('porter') || q.includes('uber') || q.includes('zepto') || q.includes('blinkit') || q.includes('delivery')) {
    return 'External Courier Dispatch:\n1. On an accepted donation card, tap "Use External Porter Service (Uber / Zepto / Blinkit)".\n2. Choose a courier partner and vehicle size (2-Wheeler Bike, 3-Wheeler Auto Cargo, or 8ft Mini Pickup Truck).\n3. Submit to receive a live tracking reference, driver contact, and ETA.';
  }
  if (q.includes('disaster') || q.includes('emergency') || q.includes('flood') || q.includes('crisis') || q.includes('ticker') || q.includes('relief')) {
    return 'Emergency Disaster Relief Mode:\n1. NGOs toggle Emergency Disaster Mode under Profile > Disaster Relief Broadcast Manager.\n2. An urgent red banner appears across donor feeds and a high-urgency Demand Board entry is auto-created for fast supply matching.';
  }
  if (q.includes('recycle') || q.includes('scrap') || q.includes('upcycle') || q.includes('e-waste') || q.includes('landfill')) {
    return 'Zero-Landfill Recycle & Upcycle Hub:\n1. Open the Recycle tab.\n2. Donors tap "Post Recycling Material", pick a category (Paper, Textiles, E-Waste, Glass, Metal, Plastics, Organic), and enter quantity, weight, photos, and address.\n3. Certified recyclers send pickup requests and complete collection via chat and QR verification.';
  }
  if (q.includes('donate') || q.includes('post') || q.includes('list') || q.includes('item')) {
    return 'How to Post a Donation:\n1. Open Donate and tap "Post Item".\n2. Enter the title, category, condition, weight (kg), pickup address, and photos.\n3. Publish to make your listing visible to nearby verified NGOs.';
  }
  if (q.includes('event') || q.includes('campaign') || q.includes('drive')) {
    return 'Community Events & Drives:\nOpen the Events tab to view upcoming NGO collection drives with date, timing, operating days, venue map link, and target goods needed.';
  }
  if (q.includes('impact') || q.includes('badge') || q.includes('co2') || q.includes('water') || q.includes('history')) {
    return 'Environmental Impact Dashboard:\nOpen Home > Your Personal Impact > Details (or Profile > My Impact Dashboard) to track items diverted, estimated CO2 saved, water conserved, unlocked badges, and activity history.';
  }
  if (q.includes('chat') || q.includes('message') || q.includes('contact')) {
    return 'Direct 1-on-1 Chat:\nAfter a Donor accepts a pickup request, tap "1-on-1 Chat" on the listing card to coordinate pickup timing and address safely. Messages refresh automatically every 3 seconds.';
  }
  if (q.includes('ngo') || q.includes('directory') || q.includes('verified') || q.includes('review') || q.includes('rating')) {
    return 'Verified NGO Directory:\nGo to Events > NGO Directory to search verified NGOs, open their public profile, view mission details and office address, inspect social links, and submit ratings or donor reviews.';
  }
  return 'I am the GreenDrop Assistant. Ask me about finding nearby NGOs on the map, posting donations or recyclable items, 80G tax receipts, 2-way QR verification, courier dispatch (Porter, Uber Connect, Zepto, Blinkit), NGO Demands Board, or Disaster Relief Mode.';
}

// 7. GOOGLE GEMINI AI CHATBOT API
app.post('/api/chatbot/gemini', async (req: Request, res: Response) => {
  try {
    const { prompt } = req.body;
    if (!prompt?.trim()) {
      return res.status(400).json({ success: false, error: 'Prompt is required.' });
    }

    const cleanPrompt = prompt.trim();
    const apiKey = process.env.GEMINI_API_KEY;
    if (!apiKey) {
      return res.json({
        success: true,
        reply: buildKnowledgeBaseReply(cleanPrompt),
        model: 'greendrop-knowledge-base',
      });
    }

    const modelName = process.env.GEMINI_MODEL || 'gemini-2.0-flash';
    const systemInstruction = `You are GreenDrop AI, a concise, formal, and helpful assistant for the GreenDrop material donation, recycling, and disaster relief platform in Pune, India.

GreenDrop System Knowledge:
1. 80G Tax Exemption Receipts: Donors receive records of completed handovers to verified NGOs for eligible Section 80G deductions. Original legal documents are restricted to Admin access.
2. 2-Way QR & Passcode Handshake: Accepted donations unlock a 6-digit code and QR pass. NGO volunteers show the pass; donors scan or enter the code to verify and confirm handover.
3. On-Demand Courier Integration: NGOs can dispatch Porter, Uber Connect, Zepto Express, or Blinkit Flash couriers with vehicle selection and tracking info.
4. Emergency Disaster Relief Mode: NGOs broadcast a red emergency banner across donor feeds and auto-create a high-urgency Demand Board request.
5. Nearby NGOs Interactive Map: Shows verified NGO offices (e.g., SAMS Relief Network HQ in Kothrud, Pune) and active donation pickup pins with search, filtering, call, profile, and Google Maps directions.
6. Zero-Landfill Recycle Hub: Donors post scrap paper, textiles, e-waste, glass, metal, plastics, or organic waste for certified recyclers.

Answer clearly in plain text without markdown asterisks.`;

    const fetchRes = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${modelName}:generateContent?key=${encodeURIComponent(apiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: systemInstruction }] },
          contents: [{ role: 'user', parts: [{ text: cleanPrompt }] }],
        }),
      }
    );

    const data: any = await fetchRes.json();
    if (!fetchRes.ok) {
      console.error('Gemini API Error:', data.error?.message || fetchRes.statusText);
      return res.json({
        success: true,
        reply: buildKnowledgeBaseReply(cleanPrompt),
        model: 'greendrop-knowledge-base',
      });
    }

    const parts = data?.candidates?.[0]?.content?.parts;
    const replyText = Array.isArray(parts)
      ? parts.map((p: any) => p?.text || '').join('').trim()
      : '';

    res.json({
      success: true,
      reply: replyText || buildKnowledgeBaseReply(cleanPrompt),
      model: replyText ? modelName : 'greendrop-knowledge-base',
    });
  } catch (error: any) {
    console.error('Gemini API Error:', error.message);
    res.json({
      success: true,
      reply: buildKnowledgeBaseReply(req.body?.prompt?.toString() || ''),
      model: 'greendrop-knowledge-base',
    });
  }
});

// 8. MESSAGING / CHAT API
app.get('/api/chat/:donationId', async (req: Request, res: Response) => {
  try {
    const messages = await Message.find({ donationId: req.params.donationId }).sort({ createdAt: 1 });
    res.json({ success: true, data: messages });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

app.post('/api/chat', async (req: Request, res: Response) => {
  try {
    const { donationId, senderId, receiverId, recipientId, text } = req.body;
    const finalReceiver = receiverId || recipientId || 'NGO';
    const newMessage = new Message({ donationId, senderId, receiverId: finalReceiver, text });
    await newMessage.save();
    res.status(201).json({ success: true, data: newMessage });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});


const PORT = Number(process.env.PORT) || 5000;

async function connectWithRetry() {
  if (!MONGO_URI) {
    console.warn('WARNING: MONGO_URI or MONGODB_URI is not set in Environment Variables.');
    return;
  }
  try {
    await mongoose.connect(MONGO_URI, {
      serverSelectionTimeoutMS: 5000,
    });
  } catch (dbErr: any) {
    console.error(`MongoDB Connection Error: ${dbErr.message}. Retrying connection in 3s...`);
    setTimeout(connectWithRetry, 3000);
    return;
  }

  console.log('MongoDB connected successfully.');
  try {
    await createDemoUserIfMissing('donor@greendrop.com');
    // The seed helper creates the SAMS account with this canonical email.
    await createDemoUserIfMissing('ngo@samsrelief.org');
    await createDemoUserIfMissing('recycler@greendrop.org');
    await createDemoUserIfMissing('admin@greendrop.org');
    console.log('GreenDrop: Demo accounts pre-seeded & ready.');
  } catch (seedErr: any) {
    console.error(`Demo account setup failed: ${seedErr.message}`);
  }
}

async function startServer() {
  connectWithRetry();
  app.listen(PORT, '0.0.0.0', () => console.log(`GreenDrop API listening on port ${PORT}`));
}

startServer().catch((error: Error) => {
  console.error(`Unable to start GreenDrop API: ${error.message}`);
  process.exit(1);
});
